module Wiki.Picture exposing (Picture(..))

import Exercises.Exercise exposing (Exercise)
import Timer.Format exposing (Format)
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
