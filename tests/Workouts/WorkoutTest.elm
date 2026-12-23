module Workouts.WorkoutTest exposing (suite)

import Exercises.Equipment exposing (Equipment(..))
import Exercises.Library as Exercises
import Expect
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Part exposing (Kind(..), Part)
import Workouts.Workout as Workout exposing (Company(..), Workout)


suite : Test
suite =
    Test.describe "Workouts.Workout"
        [ Test.test "needs the time and equipment of all its parts" <|
            \() ->
                workout ( strength, [ metcon ] )
                    |> Expect.all
                        [ Workout.totalSeconds >> Expect.equal (20 * 60)
                        , Workout.equipment >> Expect.equal [ JumpRope, Barbell ]
                        ]
        , Test.test "is described by its parts and their total time" <|
            \() ->
                Workout.describe (workout ( strength, [ metcon ] ))
                    |> Expect.equal "Strength, Metcon · 20:00"
        , Test.test "with a single part, is described by its format" <|
            \() ->
                Workout.describe (workout ( strength, [] ))
                    |> Expect.equal "Every 2:00 × 5"
        ]


workout : ( Part, List Part ) -> Workout
workout =
    Workout "test" "Test" Solo


strength : Part
strength =
    { kind = Strength
    , format = Emom { rounds = 5, everySeconds = 120 }
    , movements = [ { dose = "5", exercise = Exercises.deadlift } ]
    }


metcon : Part
metcon =
    { kind = Metcon
    , format = Amrap { seconds = 600 }
    , movements = [ { dose = "50", exercise = Exercises.doubleUnder } ]
    }
