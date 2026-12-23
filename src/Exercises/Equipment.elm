module Exercises.Equipment exposing (Equipment(..), all, name)


type Equipment
    = Barbell
    | Box
    | Dumbbells
    | JumpRope
    | Kettlebell
    | PullUpBar


all : List Equipment
all =
    [ PullUpBar, JumpRope, Kettlebell, Dumbbells, Barbell, Box ]


name : Equipment -> String
name equipment =
    case equipment of
        Barbell ->
            "Barbell"

        Box ->
            "Plyo box"

        Dumbbells ->
            "Dumbbells"

        JumpRope ->
            "Jump rope"

        Kettlebell ->
            "Kettlebell"

        PullUpBar ->
            "Pull-up bar"
