module Introduction.Library exposing (popular)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises


{-| Those that people feel most about, above the others. Half of them need no equipment, so that there is something to choose without any.
-}
popular : List Exercise
popular =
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
