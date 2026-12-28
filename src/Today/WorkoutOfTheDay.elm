module Today.WorkoutOfTheDay exposing (From, Recommendations, choose, inOrder, inTurn, notYet, recommended, refresh, spread, warmUpsFor)

import Date exposing (Date)
import Dict exposing (Dict)
import Distinct
import Exercises.Exercise exposing (Exercise)
import Library.Collection as Collection exposing (Collection)
import NonEmpty
import Remembered exposing (Remembered)
import Set exposing (Set)
import Today.Choices as Choices exposing (Choices)
import Today.Steering as Steering exposing (Trained)
import Workouts.Block exposing (Block, Kind(..))
import Workouts.Composer as Composer
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Results exposing (Results)
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)


{-| The workout of the day comes first, and then those you get when you ask for another. They are kept because composing
goes through the whole library. What does not depend on the filter is kept apart, as you change the filter several times in
a row.
-}
type Recommendations
    = Recommendations
        { prepared : Remembered PreparedFrom (Maybe Prepared)
        , recommended : Remembered RecommendedFrom (List Workout)
        }


type alias From =
    { date : Maybe Date, choices : Maybe Choices, collection : Collection, results : Maybe Results, filter : Filter, favourites : Favourites }


type alias PreparedFrom =
    { choices : Maybe Choices, collection : Collection }


type alias RecommendedFrom =
    { date : Maybe Date, preparedFrom : PreparedFrom, trained : Maybe Trained, filter : Filter, favourites : Favourites }


notYet : Recommendations
notYet =
    Recommendations { prepared = Remembered.notYet Nothing, recommended = Remembered.notYet [] }


recommended : Recommendations -> List Workout
recommended (Recommendations recommendations) =
    Remembered.value recommendations.recommended


refresh : From -> Recommendations -> Recommendations
refresh { date, choices, collection, results, filter, favourites } (Recommendations before) =
    let
        preparedFrom : PreparedFrom
        preparedFrom =
            { choices = Maybe.map Choices.forgetChanged choices, collection = collection }

        prepared : Remembered PreparedFrom (Maybe Prepared)
        prepared =
            Remembered.refresh prepareFrom preparedFrom before.prepared
    in
    Recommendations
        { prepared = prepared
        , recommended =
            Remembered.refresh (recommend (Remembered.value prepared))
                { date = date, preparedFrom = preparedFrom, trained = trainedBefore date collection results, filter = filter, favourites = favourites }
                before.recommended
        }


trainedBefore : Maybe Date -> Collection -> Maybe Results -> Maybe Trained
trainedBefore date collection results =
    Maybe.map2 (\day -> Steering.trainedBefore day (Collection.known collection).exercises) date results
        |> Maybe.andThen identity


prepareFrom : PreparedFrom -> Maybe Prepared
prepareFrom { choices, collection } =
    Maybe.map (Choices.among collection >> prepare) choices


recommend : Maybe Prepared -> RecommendedFrom -> List Workout
recommend prepared { date, trained, filter, favourites } =
    Maybe.map2 (\day -> fittingWithComposed day filter >> inOrder day trained favourites) date prepared
        |> Maybe.withDefault []


{-| One that needs a favourite can be there twice.
-}
inOrder : Date -> Maybe Trained -> Favourites -> List Workout -> List Workout
inOrder date trained favourites =
    spread
        >> Steering.betterHalf trained
        >> Tuple.mapBoth (Favourites.moreOften favourites) (Favourites.moreOften favourites)
        >> inTurn date


type Prepared
    = Prepared { workouts : List Workout, prescribed : Set (List String), warmUps : List Block, blocks : Composer.Prepared }


prepare : { library | exercises : List Exercise, blocks : List Block, workouts : List Workout } -> Prepared
prepare library =
    Prepared
        { workouts = library.workouts
        , prescribed = library.workouts |> List.filter (.remix >> (==) Nothing) |> List.map besidesWarmUp |> Set.fromList
        , warmUps = List.filter (.kind >> (==) WarmUp) library.blocks
        , blocks = Composer.prepare library
        }


{-| The warm-up can come on top of the time, so it is enough that a workout fits without it.
-}
fittingWithComposed : Date -> Filter -> Prepared -> List Workout
fittingWithComposed date filter (Prepared { workouts, prescribed, warmUps, blocks }) =
    let
        day : Int
        day =
            Date.toRataDie date

        shelf : WarmedUp.Shelf
        shelf =
            warmUpsFor filter warmUps

        warmedUp : Int -> Workout -> Workout
        warmedUp place =
            WarmedUp.add (day + place) shelf
    in
    (List.indexedMap (\place workout -> ( workout, warmedUp place workout )) workouts
        |> List.filter (\( workout, warmed ) -> List.any (Filter.matches filter) [ workout, warmed ])
        |> List.map Tuple.second
    )
        ++ (Composer.compose day filter blocks
                |> List.filter (\composed -> not (Set.member (besidesWarmUp composed) prescribed))
                |> List.indexedMap warmedUp
           )


warmUpsFor : Filter -> List Block -> WarmedUp.Shelf
warmUpsFor filter blocks =
    { filter = filter, warmUps = List.filter (\block -> block.kind == WarmUp && Filter.fits filter block) blocks }


besidesWarmUp : Workout -> List String
besidesWarmUp =
    .blocks >> NonEmpty.toList >> List.filter (.kind >> (/=) WarmUp) >> List.map .id


{-| So that the remixes of a workout do not come on days in a row.
-}
spread : List Workout -> List Workout
spread workouts =
    let
        originalId : Workout -> String
        originalId =
            Workout.original >> .id >> WarmedUp.idWithout

        versions : Dict String (List Workout)
        versions =
            List.foldr (\workout -> Dict.update (originalId workout) (Maybe.withDefault [] >> (::) workout >> Just)) Dict.empty workouts

        originals : List { id : String }
        originals =
            List.map (\workout -> { id = originalId workout }) workouts |> Distinct.byId

        count : Float
        count =
            toFloat (List.length originals)

        places : Int -> { id : String } -> List ( Float, Workout )
        places number { id } =
            let
                ofOriginal : List Workout
                ofOriginal =
                    Dict.get id versions |> Maybe.withDefault []
            in
            List.indexedMap
                (\turn workout ->
                    ( goingRound (toFloat number / count + toFloat turn / toFloat (List.length ofOriginal))
                    , workout
                    )
                )
                ofOriginal
    in
    originals
        |> List.indexedMap places
        |> List.concat
        |> List.sortBy Tuple.first
        |> List.map Tuple.second


goingRound : Float -> Float
goingRound place =
    place - toFloat (floor place)


inTurn : Date -> ( List Workout, List Workout ) -> List Workout
inTurn date ( better, others ) =
    startingToday date better ++ startingToday date others


{-| Skipping one gives the next, and after the last one the first.
-}
choose : { skipped : Int } -> List Workout -> Maybe Workout
choose { skipped } =
    NonEmpty.fromList >> Maybe.map (NonEmpty.getCycling skipped)


startingToday : Date -> List Workout -> List Workout
startingToday date workouts =
    let
        start : Int
        start =
            modBy (max 1 (List.length workouts)) (Date.toRataDie date)
    in
    List.drop start workouts ++ List.take start workouts
