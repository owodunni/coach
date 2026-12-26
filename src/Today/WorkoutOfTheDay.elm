module Today.WorkoutOfTheDay exposing (choose, fitting, withComposed)

import Date exposing (Date)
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
    in
    library.workouts
        ++ (Composer.compose (Date.toRataDie date) (Maybe.withDefault Filter.init filter) library
                |> List.filter (\composed -> not (List.member (blockIds composed) (List.map blockIds library.workouts)))
           )


{-| Before you set a filter, a workout fits when it needs neither equipment nor a partner.
-}
fitting : Maybe Filter -> List Workout -> List Workout
fitting filter =
    List.filter (Filter.matches (Maybe.withDefault Filter.init filter))


{-| Skipping one gives the next, and after the last one the first. The others come up once you have
skipped every one of the better half.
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
