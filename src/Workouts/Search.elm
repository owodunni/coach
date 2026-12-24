module Workouts.Search exposing (matches)

import Search
import Workouts.Workout as Workout exposing (Workout)


{-| Looks in what the list shows of a workout, and in the names of its exercises.
-}
matches : String -> Workout -> Bool
matches search workout =
    (workout.name :: Workout.describeWithNeeds workout :: List.map .name (Workout.exercises workout))
        |> List.any (\text -> Search.isIn text search)
