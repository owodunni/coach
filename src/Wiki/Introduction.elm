module Wiki.Introduction exposing (Introduction, title)

import Exercises.Exercise exposing (Exercise)
import Timer.Format exposing (Format)
import Wiki.Word exposing (Definition)
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription exposing (Prescription)
import Workouts.Workout exposing (Workout)


type alias Introduction =
    { zoomedIn : Workout
    , paths : List (List Definition)
    , withEveryKind : Workout
    , fromLibrary : Workout
    , asPrescribed : BlockResult
    , scaled : BlockResult
    , takingTurns : Prescription
    , restsThatDiffer : Prescription
    , oneAfterTheOther : List Prescription
    , formats : List ( Definition, Format )
    , exercise : Exercise
    }


title : String
title =
    "The language of CrossFit"
