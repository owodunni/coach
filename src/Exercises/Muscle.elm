module Exercises.Muscle exposing (Muscle(..), all)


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
