module Today.WorkoutOfTheDay exposing (choose, fitting, spread, withComposed)

import Date exposing (Date)
import Distinct
import Exercises.Exercise exposing (Exercise)
import NonEmpty
import Workouts.Block exposing (Block)
import Workouts.Composer as Composer
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Workout exposing (Workout)


withComposed : Date -> Maybe Filter -> { library | exercises : List Exercise, blocks : List Block, workouts : List Workout } -> List Workout
withComposed date filter library =
    let
        blockIds : Workout -> List String
        blockIds =
            .blocks >> NonEmpty.toList >> List.map .id

        prescribed : List (List String)
        prescribed =
            library.workouts |> List.filter (.remix >> (==) Nothing) |> List.map blockIds
    in
    library.workouts
        ++ (Composer.compose (Date.toRataDie date) (Maybe.withDefault Filter.init filter) library
                |> List.filter (\composed -> not (List.member (blockIds composed) prescribed))
           )


{-| Before you set a filter, a workout fits when it needs neither equipment nor a partner.
-}
fitting : Maybe Filter -> List Workout -> List Workout
fitting filter =
    List.filter (Filter.matches (Maybe.withDefault Filter.init filter))


{-| So that the remixes of a workout do not come on days in a row: they are as far apart as they can be, going round.
-}
spread : List Workout -> List Workout
spread workouts =
    let
        originals : List String
        originals =
            workouts |> List.map originalOf |> Distinct.by identity

        places : Int -> String -> List ( Float, Workout )
        places number original =
            let
                versions : List Workout
                versions =
                    List.filter (originalOf >> (==) original) workouts
            in
            versions
                |> List.indexedMap
                    (\turn workout ->
                        ( goingRound (toFloat number / toFloat (List.length originals) + toFloat turn / toFloat (List.length versions))
                        , workout
                        )
                    )
    in
    originals
        |> List.indexedMap places
        |> List.concat
        |> List.sortBy Tuple.first
        |> List.map Tuple.second


goingRound : Float -> Float
goingRound place =
    place - toFloat (floor place)


originalOf : Workout -> String
originalOf { id, remix } =
    remix |> Maybe.map (.original >> .id) |> Maybe.withDefault id


{-| Skipping one gives the next, and after the last one the first.
-}
choose : Date -> { skipped : Int } -> ( List Workout, List Workout ) -> Maybe Workout
choose date { skipped } ( better, others ) =
    startingToday date better
        ++ startingToday date others
        |> NonEmpty.fromList
        |> Maybe.map (NonEmpty.getCycling skipped)


startingToday : Date -> List Workout -> List Workout
startingToday date workouts =
    let
        start : Int
        start =
            modBy (max 1 (List.length workouts)) (Date.toRataDie date)
    in
    List.drop start workouts ++ List.take start workouts
