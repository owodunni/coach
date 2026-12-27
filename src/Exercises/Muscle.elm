module Exercises.Muscle exposing (Muscle(..), all, name)


type Muscle
    = Quads
    | Glutes
    | Hamstrings
    | LowerBack
    | Calves
    | Shins
    | Chest
    | Shoulders
    | Triceps
    | UpperBack
    | Traps
    | Biceps
    | Forearms
    | Abs
    | Obliques


all : List Muscle
all =
    [ Quads, Glutes, Hamstrings, LowerBack, Calves, Shins, Chest, Shoulders, Triceps, UpperBack, Traps, Biceps, Forearms, Abs, Obliques ]


name : Muscle -> String
name muscle =
    case muscle of
        Quads ->
            "Quads"

        Glutes ->
            "Glutes"

        Hamstrings ->
            "Hamstrings"

        LowerBack ->
            "Lower back"

        Calves ->
            "Calves"

        Shins ->
            "Shins"

        Chest ->
            "Chest"

        Shoulders ->
            "Shoulders"

        Triceps ->
            "Triceps"

        UpperBack ->
            "Upper back"

        Traps ->
            "Traps"

        Biceps ->
            "Biceps"

        Forearms ->
            "Forearms"

        Abs ->
            "Abs"

        Obliques ->
            "Obliques"
