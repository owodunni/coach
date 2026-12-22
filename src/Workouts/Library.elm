module Workouts.Library exposing (Entry, Library, exercise, workout)

import Exercises.Exercise exposing (Exercise)
import Workouts.Workout exposing (Workout)


type alias Library =
    { exercises : List Exercise
    , workouts : List Entry
    }


type alias Entry =
    { id : String
    , workout : Workout
    }


exercise : String -> Library -> Maybe Exercise
exercise id library =
    library.exercises |> List.filter (\known -> known.id == id) |> List.head


workout : String -> Library -> Maybe Workout
workout id library =
    library.workouts |> List.filter (\entry -> entry.id == id) |> List.head |> Maybe.map .workout
