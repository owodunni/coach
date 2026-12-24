module Workouts.Search exposing (matches)

import Workouts.Workout as Workout exposing (Workout)


{-| Looks in what the list shows of a workout, and in the names of its exercises.
-}
matches : String -> Workout -> Bool
matches text workout =
    (workout.name :: Workout.describeWithNeeds workout :: List.map .name (Workout.exercises workout))
        |> List.any (simplified >> String.contains (simplified text))


simplified : String -> String
simplified =
    String.trim >> String.toLower
