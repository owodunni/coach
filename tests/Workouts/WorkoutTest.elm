module Workouts.WorkoutTest exposing (suite)

import Exercises.Equipment exposing (Equipment(..))
import Exercises.Library as Exercises
import Expect
import Fuzzers
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Block exposing (Block, Kind(..), MainBlock, MainKind(..))
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Company(..), Workout)


suite : Test
suite =
    Test.describe "Workouts.Workout"
        [ Test.test "needs the time and equipment of all its blocks" <|
            \() ->
                workout ( strength, [ metcon ] )
                    |> Expect.all
                        [ Workout.totalSeconds >> Expect.equal (20 * 60)
                        , Workout.equipment >> Expect.equal [ JumpRope, Barbell ]
                        ]
        , Test.test "is described by its blocks and their total time" <|
            \() ->
                Workout.describe (workout ( strength, [ metcon ] ))
                    |> Expect.equal "Strength, Metcon · 20:00"
        , Test.test "with a single block, is described by its format" <|
            \() ->
                Workout.describe (workout ( strength, [] ))
                    |> Expect.equal "Every 2:00 × 5"
        , Test.fuzz Fuzzers.workout "starts with the warm-up, and leads up to each main block with its skills" <|
            \found ->
                Workout.blocks found
                    |> NonEmpty.toList
                    |> Expect.equal
                        (List.map (Block WarmUp) (List.filterMap identity [ found.warmUp ])
                            ++ List.concatMap
                                (\main -> List.map (Block Skill) main.skills ++ [ Block (Main main.kind) main.prescription ])
                                (NonEmpty.toList found.mainBlocks)
                        )
        ]


workout : NonEmpty MainBlock -> Workout
workout =
    Workout "test" "Test" Solo Nothing


strength : MainBlock
strength =
    { skills = []
    , kind = Strength
    , prescription =
        { format = Emom { rounds = 5, everySeconds = 120 }
        , rounds = ( ( Set.reps 5 Exercises.deadlift, [] ), [] )
        }
    }


metcon : MainBlock
metcon =
    { skills = []
    , kind = Metcon
    , prescription =
        { format = Amrap { seconds = 600 }
        , rounds = ( ( Set.reps 50 Exercises.doubleUnder, [] ), [] )
        }
    }
