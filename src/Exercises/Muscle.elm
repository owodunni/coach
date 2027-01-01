module Exercises.Muscle exposing (Muscle(..), all)


type Muscle
    = Quads
    | Glutes
    | Hamstrings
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
    | LowerBack


all : List Muscle
all =
    [ Quads, Glutes, Hamstrings, Calves, Shins, Chest, Shoulders, Triceps, UpperBack, Traps, Biceps, Forearms, Abs, Obliques, LowerBack ]
