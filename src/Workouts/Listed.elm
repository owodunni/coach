module Workouts.Listed exposing (Listed, from, matches)

import Library.Own as Own
import Workouts.Workout as Workout exposing (Workout)


{-| A workout with what the list says of it, and where a search looks. Both are made once for a library, as you
search again with every letter.
-}
type alias Listed =
    { workout : Workout, detail : String, searched : String }


from : Workout -> Listed
from workout =
    { workout = workout
    , detail = Own.describeWorkout workout
    , searched = workout.name :: Workout.describeWithNeeds workout :: List.map .name (Workout.exercises workout) |> String.join "\n" |> String.toLower
    }


matches : String -> List Listed -> List Listed
matches search =
    let
        wanted : String
        wanted =
            search |> String.trim |> String.toLower
    in
    if wanted == "" then
        identity

    else
        List.filter (.searched >> String.contains wanted)
