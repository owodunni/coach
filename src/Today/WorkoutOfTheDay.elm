module Today.WorkoutOfTheDay exposing (choose, fitting, withComposed)

import Date exposing (Date)
import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Workouts.Block exposing (Block)
import Workouts.Composer as Composer
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Workout exposing (Workout)


{-| The workouts of the library, and those composed for the filter that have other blocks.
-}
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


{-| Skipping one gives the next, and after the last one the first.
-}
choose : Date -> { skipped : Int } -> NonEmpty Workout -> Workout
choose date { skipped } =
    NonEmpty.getCycling (Date.toRataDie date + skipped)
