module Workouts.AttemptTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Timer.Format as Format exposing (Format(..))
import Workouts.Attempt as Attempt exposing (Attempt, Change(..), Rating(..))
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Prescription as Prescription exposing (Overview(..))
import Workouts.Set as Set exposing (Load(..), Set, Target(..))


suite : Test
suite =
    Test.describe "Workouts.Attempt"
        [ Test.fuzz Fuzzers.attempt "is Rx when nothing is changed, and then follows the prescription" <|
            \{ block } ->
                Attempt.start (always Nothing) [] block
                    |> Expect.all
                        [ Attempt.rating >> Expect.equal Rx
                        , Attempt.prescriptionToDo >> Expect.equal block.prescription
                        ]
        , Test.test "a substitute makes it scaled, and leaves the load behind" <|
            \() ->
                Attempt.start (always Nothing) [ ( Exercises.cleanAndJerk, SubstituteWith 1 Exercises.dumbbellSnatch ) ] block21
                    |> Expect.all
                        [ Attempt.rating >> Expect.equal Scaled
                        , .block >> Expect.equal block21
                        , .changes >> Expect.equal [ ( Exercises.cleanAndJerk, SubstituteWith 1 Exercises.dumbbellSnatch ) ]
                        , sets >> Expect.equal [ Set.reps 21 Exercises.dumbbellSnatch, Set.reps 21 Exercises.toesToBar ]
                        ]
        , Test.test "a substitute can take twice as much, but a time stays the same" <|
            \() ->
                Block.unnamed (Main Metcon)
                    { format = ForTime { rounds = 1, rests = Format.noRest, capSeconds = 600 }
                    , rounds = ( [ Set.reps 30 Exercises.doubleUnder, Set.doing (Seconds 40) Exercises.doubleUnder ], [] )
                    }
                    |> Attempt.start (always Nothing) [ ( Exercises.doubleUnder, SubstituteWith 2 Exercises.singleUnder ) ]
                    |> sets
                    |> Expect.equal [ Set.reps 60 Exercises.singleUnder, Set.doing (Seconds 40) Exercises.singleUnder ]
        , Test.test "does not say twice as much of what is only done for a time" <|
            \() ->
                Block.unnamed (Main Metcon) { format = Amrap { seconds = 60 }, rounds = ( [ Set.doing (Seconds 30) Exercises.doubleUnder ], [] ) }
                    |> Attempt.start (always Nothing) []
                    |> Attempt.changeableExercises Exercises.all
                    |> List.concatMap (Tuple.second >> List.map Attempt.changeName)
                    |> Expect.equal [ "Single-unders", "Jumping jacks" ]
        , Test.test "shows what a substitute is instead of, with more repetitions of a rep scheme" <|
            \() ->
                Block.unnamed (Main Metcon)
                    { format = ForTime { rounds = 2, rests = Format.noRest, capSeconds = 600 }
                    , rounds = ( [ Set.reps 50 Exercises.doubleUnder, Set.reps 50 Exercises.sitUp ], [ [ Set.reps 40 Exercises.doubleUnder, Set.reps 40 Exercises.sitUp ] ] )
                    }
                    |> Attempt.start (always Nothing) [ ( Exercises.doubleUnder, SubstituteWith 2 Exercises.singleUnder ) ]
                    |> Attempt.overview
                    |> Expect.equal
                        (EveryRound
                            [ { amount = "100-80", load = Nothing, note = Nothing, options = ( Exercises.singleUnder, [] ), insteadOf = Just Exercises.doubleUnder }
                            , { amount = "50-40", load = Nothing, note = Nothing, options = ( Exercises.sitUp, [] ), insteadOf = Nothing }
                            ]
                        )
        , Test.test "a scaling is noted beside the exercise" <|
            \() ->
                Attempt.start (always Nothing) [ ( Exercises.cleanAndJerk, Scale "lighter" ) ] block21
                    |> sets
                    |> List.map Set.name
                    |> Expect.equal [ "Clean and jerks, lighter", "Toes-to-bar" ]
        , Test.test "a smaller target takes the place of the target, in the sets that have one" <|
            \() ->
                let
                    burpees : Set
                    burpees =
                        Set.reps 60 Exercises.burpee
                in
                Block.unnamed (Main Metcon) { format = Amrap { seconds = 600 }, rounds = ( [ { burpees | smallerTarget = Just (Reps 45) }, Set.reps 10 Exercises.burpee ], [] ) }
                    |> Attempt.start (always Nothing) [ ( Exercises.burpee, ScaleTo ( Reps 45, [] ) ) ]
                    |> Expect.all
                        [ Attempt.rating >> Expect.equal Scaled
                        , sets >> List.map .target >> Expect.equal [ Reps 45, Reps 10 ]
                        ]
        , Test.test "offers a lighter load only where there is one in kilograms" <|
            \() ->
                Attempt.start (always Nothing) [] block21
                    |> Attempt.changeableExercises Exercises.all
                    |> List.filter (\( _, changes ) -> List.member (Scale "lighter") changes)
                    |> List.map (Tuple.first >> .name)
                    |> Expect.equal [ "Clean and jerks" ]
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.all)) "is Rx whichever options you pick, and every pick is one that the set offers" <|
            \block ->
                let
                    attempt : Attempt
                    attempt =
                        Attempt.start (NonEmpty.last >> Just) [] block
                in
                Expect.all
                    [ Attempt.rating >> Expect.equal Rx
                    , sets >> List.map .options >> Expect.equal (Prescription.allSets block.prescription |> List.map (\{ options } -> ( NonEmpty.last options, [] )))
                    ]
                    attempt
        , Test.test "picking an option keeps the load, and then you can change it" <|
            \() ->
                Attempt.start (\_ -> Just Exercises.dumbbellSnatch) [ ( Exercises.dumbbellSnatch, Scale "lighter" ) ] cleanOrSnatch
                    |> Expect.all
                        [ Attempt.rating >> Expect.equal Scaled
                        , sets >> List.map (\set -> ( Set.name set, set.load )) >> Expect.equal [ ( "Dumbbell snatches, lighter", Just (Kilograms { men = 61, women = 43 }) ) ]
                        ]
        , Test.test "a change to an option picks it, until you pick another" <|
            \() ->
                let
                    pickedWith : Maybe Exercise -> ( List String, Rating )
                    pickedWith picked =
                        Attempt.start (always picked) [ ( Exercises.dumbbellSnatch, Scale "lighter" ) ] cleanOrSnatch
                            |> (\attempt -> ( List.map (Tuple.second >> .name) attempt.picks, Attempt.rating attempt ))
                in
                [ Nothing, Just Exercises.cleanAndJerk ]
                    |> List.map pickedWith
                    |> Expect.equal [ ( [ "Dumbbell snatches" ], Scaled ), ( [ "Clean and jerks" ], Rx ) ]
        , Test.test "offers no changes to what you still have to pick, and no option as a substitute" <|
            \() ->
                let
                    offeredAfter : Maybe Exercise -> List ( String, List Change )
                    offeredAfter picked =
                        Attempt.start (\_ -> picked) [] cleanOrSnatch
                            |> Attempt.changeableExercises Exercises.all
                            |> List.map (Tuple.mapFirst .name)
                in
                Expect.all
                    [ \() -> offeredAfter Nothing |> Expect.equal []
                    , \() -> offeredAfter (Just Exercises.cleanAndJerk) |> Expect.equal [ ( "Clean and jerks", [ Scale "lighter" ] ) ]
                    ]
                    ()
        , Test.test "does not take what the block does not offer" <|
            \() ->
                Attempt.start (\_ -> Just Exercises.burpee) [ ( Exercises.toesToBar, Scale "with wings" ) ] cleanOrSnatch
                    |> Expect.all [ .picks >> Expect.equal [], .changes >> Expect.equal [] ]
        ]


cleanOrSnatch : Block
cleanOrSnatch =
    Block.unnamed (Main Metcon)
        { format = ForTime { rounds = 1, rests = Format.noRest, capSeconds = 600 }
        , rounds = ( [ Set.reps 21 Exercises.cleanAndJerk |> Set.withOption Exercises.dumbbellSnatch |> Set.lifting (Kilograms { men = 61, women = 43 }) ], [] )
        }


sets : Attempt -> List Set
sets attempt =
    Prescription.allSets (Attempt.prescriptionToDo attempt)


block21 : Block
block21 =
    Block.unnamed (Main Metcon)
        { format = ForTime { rounds = 1, rests = Format.noRest, capSeconds = 600 }
        , rounds =
            ( [ Set.reps 21 Exercises.cleanAndJerk |> Set.lifting (Kilograms { men = 61, women = 43 }), Set.reps 21 Exercises.toesToBar ]
            , []
            )
        }
