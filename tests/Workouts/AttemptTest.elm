module Workouts.AttemptTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzzers
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Attempt as Attempt exposing (Attempt, Change(..), Rating(..))
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Prescription as Prescription
import Workouts.Set as Set exposing (Load(..), Set)


suite : Test
suite =
    Test.describe "Workouts.Attempt"
        [ Test.fuzz Fuzzers.attempt "is Rx when nothing is changed, and then follows the prescription" <|
            \{ block } ->
                Attempt.start (\_ -> Nothing) block
                    |> Expect.all
                        [ Attempt.rating >> Expect.equal Rx
                        , Attempt.prescriptionWithChanges >> Expect.equal block.prescription
                        ]
        , Test.test "a substitute makes it scaled, and leaves the load behind" <|
            \() ->
                Attempt.start (choose Exercises.cleanAndJerk (SubstituteWith Exercises.dumbbellSnatch)) block21
                    |> Expect.all
                        [ Attempt.rating >> Expect.equal Scaled
                        , .block >> Expect.equal block21
                        , .changes >> Expect.equal [ ( Exercises.cleanAndJerk, SubstituteWith Exercises.dumbbellSnatch ) ]
                        , sets >> Expect.equal [ Set.reps 21 Exercises.dumbbellSnatch, Set.reps 21 Exercises.toesToBar ]
                        ]
        , Test.test "a scaling is noted beside the exercise" <|
            \() ->
                Attempt.start (choose Exercises.cleanAndJerk (Scale "lighter")) block21
                    |> sets
                    |> List.map Set.name
                    |> Expect.equal [ "Clean and jerks, lighter", "Toes-to-bar" ]
        , Test.test "offers a lighter load only where there is one in kilograms" <|
            \() ->
                Attempt.changeableExercises block21
                    |> List.filter (\( _, changes ) -> List.member (Scale "lighter") changes)
                    |> List.map (Tuple.first >> .name)
                    |> Expect.equal [ "Clean and jerks" ]
        ]


choose : Exercise -> Change -> Exercise -> Maybe Change
choose exercise change candidate =
    if candidate.id == exercise.id then
        Just change

    else
        Nothing


sets : Attempt -> List Set
sets attempt =
    Prescription.allSets (Attempt.prescriptionWithChanges attempt)


block21 : Block
block21 =
    { kind = Main Metcon
    , prescription =
        { format = ForTime { rounds = 1, capSeconds = 600 }
        , rounds =
            ( ( Set.reps 21 Exercises.cleanAndJerk |> Set.lifting (Kilograms { men = 61, women = 43 })
              , [ Set.reps 21 Exercises.toesToBar ]
              )
            , []
            )
        }
    }
