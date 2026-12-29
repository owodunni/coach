module Wiki.Picture exposing (Picture(..))

import Exercises.Exercise exposing (Exercise)
import Exercises.Muscle exposing (Muscle)
import Exercises.Zones exposing (Zone)
import Timer.Format exposing (Format)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import Workouts.Block exposing (Block)
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription exposing (Prescription)
import Workouts.Set exposing (Set)
import Workouts.Workout exposing (Workout)


type Picture
    = Zoom Workout
    | Blocks Workout
    | Rounds Prescription
    | PartsOfSet Set
    | Pace Format
    | Result BlockResult
    | WaysToFit Exercise
    | Muscles Exercise
    | OneZone Zone
    | OneMuscle Muscle
    | Scores (List ( String, Block ))
    | Chances (List ( String, WorkoutOfTheDay.Candidate ))
