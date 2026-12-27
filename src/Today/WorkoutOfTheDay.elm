module Today.WorkoutOfTheDay exposing (Prepared, choose, fitting, fittingWithComposed, inTurn, prepare, recommendations, spread, warmUpsFor)

import Date exposing (Date)
import Dict exposing (Dict)
import Distinct
import Exercises.Exercise exposing (Exercise)
import NonEmpty
import Set exposing (Set)
import Today.Steering as Steering exposing (Trained)
import Workouts.Block exposing (Block, Kind(..))
import Workouts.Composer as Composer
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)


{-| One that needs a favourite can be there twice.
-}
recommendations : Date -> Maybe Trained -> Favourites -> List Workout -> List Workout
recommendations date trained favourites =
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
fittingWithComposed : Date -> Maybe Filter -> Prepared -> List Workout
fittingWithComposed date filter (Prepared { workouts, prescribed, warmUps, blocks }) =
    let
        chosen : Filter
        chosen =
            Maybe.withDefault Filter.init filter

        day : Int
        day =
            Date.toRataDie date

        shelf : WarmedUp.Shelf
        shelf =
            warmUpsFor chosen warmUps

        warmedUp : Int -> Workout -> Workout
        warmedUp place =
            WarmedUp.add (day + place) shelf
    in
    (List.indexedMap (\place workout -> ( workout, warmedUp place workout )) workouts
        |> List.filter (\( workout, warmed ) -> not (List.isEmpty (fitting filter [ workout, warmed ])))
        |> List.map Tuple.second
    )
        ++ (Composer.compose day chosen blocks
                |> List.filter (\composed -> not (Set.member (besidesWarmUp composed) prescribed))
                |> List.indexedMap warmedUp
           )


warmUpsFor : Filter -> List Block -> WarmedUp.Shelf
warmUpsFor filter blocks =
    { filter = filter, warmUps = List.filter (\block -> block.kind == WarmUp && Filter.fits filter block) blocks }


besidesWarmUp : Workout -> List String
besidesWarmUp =
    .blocks >> NonEmpty.toList >> List.filter (.kind >> (/=) WarmUp) >> List.map .id


{-| Before you set a filter, a workout fits when it needs neither equipment nor a partner.
-}
fitting : Maybe Filter -> List Workout -> List Workout
fitting filter =
    List.filter (Filter.matches (Maybe.withDefault Filter.init filter))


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
