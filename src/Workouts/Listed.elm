module Workouts.Listed exposing (Listed, from, matches)

import Workouts.Workout as Workout exposing (Workout)


{-| Where a search looks is put together once, as you search again with every letter.
-}
type alias Listed =
    { workout : Workout, searched : String }


from : Workout -> Listed
from workout =
    { workout = workout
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
