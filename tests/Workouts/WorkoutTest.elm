module Workouts.WorkoutTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Block as Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Prescription as Prescription
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Workout"
        [ Test.test "needs the time and equipment of all its blocks" <|
            \() ->
                workout ( strength, [ metcon ] )
                    |> Expect.all
                        [ Workout.totalSeconds >> Expect.equal (20 * 60)
                        , Workout.equipment >> Expect.equal [ Equipment.barbell, Equipment.jumpRope ]
                        ]
        , Test.fuzz Fuzzers.workout "uses the exercises of all its blocks, and no others" <|
            \found ->
                let
                    ids : List String
                    ids =
                        NonEmpty.toList found.blocks |> List.concatMap (.prescription >> Prescription.allSets) |> List.map (.exercise >> .id)
                in
                Exercises.all
                    |> List.filter (\exercise -> Workout.uses exercise found)
                    |> Expect.equal (List.filter (\{ id } -> List.member id ids) Exercises.all)
        , Test.test "is described by its blocks and their total time" <|
            \() ->
                Workout.describe (workout ( strength, [ metcon ] ))
                    |> Expect.equal "Strength, Metcon · 20:00"
        , Test.test "with a single block, is described by its format" <|
            \() ->
                Workout.describe (workout ( strength, [] ))
                    |> Expect.equal "Every 2:00 × 5"
        , Test.fuzz Fuzzers.workout "taking its last main block away leaves no workout" <|
            \{ blocks } ->
                NonEmpty.toList blocks
                    |> List.filter (Block.isMain >> not)
                    |> Workout.arrange
                    |> Expect.err
        , Test.fuzz (Fuzz.list (Fuzzers.block (Fuzz.constant Exercises.airSquat))) "blocks end up where they belong, once there is a main block" <|
            \blocks ->
                List.foldl Workout.insert [ strength ] blocks
                    |> Workout.arrange
                    |> Expect.ok
        , Test.test "a skill block goes before what it is paired with" <|
            \() ->
                Workout.insert { skill | pairings = [ metcon.id ] } [ strength, metcon ]
                    |> List.map .id
                    |> Expect.equal [ strength.id, skill.id, metcon.id ]
        , Test.test "one block for partners makes it a workout for partners" <|
            \() ->
                workout ( strength, [ { metcon | company = WithPartner } ] )
                    |> Workout.company
                    |> Expect.equal WithPartner
        ]


workout : NonEmpty Block -> Workout
workout =
    Workout "test" "Test"


strength : Block
strength =
    { skill
        | id = "strength"
        , kind = Main Strength
        , prescription =
            { format = Emom { rounds = 5, everySeconds = 120 }
            , rounds = ( ( Set.reps 5 Exercises.deadlift, [] ), [] )
            }
    }


metcon : Block
metcon =
    { skill
        | id = "metcon"
        , kind = Main Metcon
        , prescription =
            { format = Amrap { seconds = 600 }
            , rounds = ( ( Set.reps 50 Exercises.doubleUnder, [] ), [] )
            }
    }


skill : Block
skill =
    { id = "skill"
    , name = "Test"
    , kind = SkillBlock
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 60 }
        , rounds = ( ( Set.reps 50 Exercises.singleUnder, [] ), [] )
        }
    , pairings = []
    }
