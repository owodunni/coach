module Introduction.Library exposing (exercises)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises


{-| Those that people feel most about. Half of them need no equipment, so that there is something to choose without any.
-}
exercises : List Exercise
exercises =
    [ Exercises.burpee
    , Exercises.run
    , Exercises.pullUp
    , Exercises.doubleUnder
    , Exercises.thruster
    , Exercises.boxJump
    , Exercises.deadlift
    , Exercises.pushUp
    , Exercises.lunge
    , Exercises.sitUp
    ]
