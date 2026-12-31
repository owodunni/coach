module Workouts.MadePossibleTest exposing (suite)

import ById
import Exercises.Exercise exposing (Exercise, Substitute(..))
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import Id
import NonEmpty
import Samples
import Test exposing (Test)
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.MadePossible as MadePossible
import Workouts.Prescription as Prescription
import Workouts.Set as Set exposing (Load(..), Possible, Set)
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.MadePossible"
        [ Test.fuzz2 Fuzzers.workout possible "makes all of it possible, and leaves the blocks you can do" <|
            \workout wanted ->
                case withSubstitutes wanted workout of
                    Just made ->
                        List.map2 Tuple.pair (toList workout) (toList made)
                            |> List.filter (\( before, after ) -> not (canDo wanted after) || (canDo wanted before && after /= before))
                            |> Expect.equal []

                    Nothing ->
                        Expect.equal False (List.all (canDo wanted) (toList workout))
        , Test.fuzz2 Fuzzers.workout possible "is possible when every block has enough substitutes, but not for too many exercises, unless it is strength or a video" <|
            \workout wanted ->
                let
                    toReplaceIn : Block -> List Exercise
                    toReplaceIn { prescription } =
                        Prescription.exercises prescription |> List.filter (Set.isPossible wanted >> not)

                    areFewEnough : Bool
                    areFewEnough =
                        toList workout |> List.concatMap toReplaceIn |> List.map .id |> WithSubstitutes.areFewEnough

                    substitutesFor : Block -> Exercise -> List Substitute
                    substitutesFor block { substitutes } =
                        List.filter (\(Substitute _ id) -> not (Block.uses id block) && isPossible wanted id) substitutes

                    hasEnough : Block -> Bool
                    hasEnough block =
                        let
                            toReplace : List Exercise
                            toReplace =
                                toReplaceIn block
                        in
                        canDo wanted block
                            || (block.kind
                                    /= Main Strength
                                    && canDo wanted { block | prescription = { format = block.prescription.format, rounds = ( [], [] ) } }
                                    && List.all (\exercise -> List.length (substitutesFor block exercise) >= List.length toReplace) toReplace
                               )
                in
                if workout.remix == Nothing && areFewEnough && List.all hasEnough (toList workout) then
                    withSubstitutes wanted workout |> Expect.notEqual Nothing

                else
                    Expect.pass
        , Test.test "a block that you avoid need not be possible, as another takes its place" <|
            \() ->
                let
                    workout : Workout
                    workout =
                        metcon [ Set.reps 10 (needsBar "one" []) ]

                    withAvoided : List Id.BlockId -> Maybe Workout
                    withAvoided avoided =
                        MadePossible.withSubstitutes (always Nothing) { exercises = { equipment = [], avoided = [] }, substitutes = { equipment = [], avoided = [] }, avoidedBlocks = avoided } workout
                in
                ( withAvoided [], withAvoided [ Id.fromString "test" ] ) |> Expect.equal ( Nothing, Just workout )
        , Test.test "puts in substitutes for two exercises at most, however often each comes" <|
            \() ->
                let
                    setFor : ( String, Exercise ) -> Set
                    setFor ( name, substitute ) =
                        Set.reps 10 (needsBar name [ substitute ])

                    two : List Set
                    two =
                        List.map setFor [ ( "one", Exercises.burpee ), ( "other", Exercises.sitUp ) ]
                in
                [ two ++ two, setFor ( "third", Exercises.airSquat ) :: two ]
                    |> List.map (metcon >> withSubstitutes { equipment = [], avoided = [] } >> Maybe.map toDoOf)
                    |> Expect.equal [ Just [ "Burpees", "Sit-ups", "Burpees", "Sit-ups" ], Nothing ]
        , Test.test "takes another substitute when the first is the only one for something else" <|
            \() ->
                metcon [ Set.reps 10 (needsBar "one" [ Exercises.burpee, Exercises.sitUp ]), Set.reps 10 (needsBar "other" [ Exercises.burpee ]) ]
                    |> withoutEquipment
                    |> toDoOf
                    |> Expect.equal [ "Sit-ups", "Burpees" ]
        , Test.test "with a choice, takes the substitute of the first option that has one, and only when none is possible" <|
            \() ->
                [ [ needsBar "one" [], needsBar "other" [ Exercises.burpee ] ], [ needsBar "one" [ Exercises.burpee ], Exercises.sitUp ] ]
                    |> List.map
                        (\options ->
                            case options of
                                first :: others ->
                                    metcon [ List.foldl Set.withOption (Set.reps 10 first) others ] |> withoutEquipment |> toDoOf

                                [] ->
                                    []
                        )
                    |> Expect.equal [ [ "Burpees" ], [ "one", "Sit-ups" ] ]
        , Test.test "only the exercises that stay keep their load" <|
            \() ->
                metcon [ heavy (needsBar "one" [ Exercises.burpee ]), heavy Exercises.airSquat ]
                    |> withoutEquipment
                    |> Workout.prescriptions
                    |> List.concatMap Prescription.allSets
                    |> List.map .load
                    |> Expect.equal [ Nothing, Just Heavy ]
        ]


possible : Fuzz.Fuzzer Possible
possible =
    Fuzz.map2 (\filter avoided -> { equipment = filter.equipment, avoided = List.map .id avoided }) Fuzzers.filter (Fuzz.listOfLengthBetween 0 4 Fuzzers.exercise)


isPossible : Possible -> Id.ExerciseId -> Bool
isPossible wanted id =
    ById.find id Exercises.all |> Maybe.map (Set.isPossible wanted) |> Maybe.withDefault False


withSubstitutes : Possible -> Workout -> Maybe Workout
withSubstitutes wanted =
    MadePossible.withSubstitutes (\id -> ById.find id Exercises.all) { exercises = wanted, substitutes = wanted, avoidedBlocks = [] }


canDo : Possible -> Block -> Bool
canDo wanted { prescription } =
    Prescription.isPossible wanted prescription


toList : Workout -> List Block
toList =
    Workout.blocksToDo >> NonEmpty.toList


withoutEquipment : Workout -> Workout
withoutEquipment workout =
    withSubstitutes { equipment = [], avoided = [] } workout |> Maybe.withDefault workout


metcon : List Set -> Workout
metcon sets =
    Samples.workout "test" ( Samples.block "test" (Main Metcon) (Samples.amrap 600 sets), [] )


heavy : Exercise -> Set
heavy =
    Set.reps 5 >> Set.lifting Heavy


needsBar : String -> List Exercise -> Exercise
needsBar name substitutes =
    let
        pullUp : Exercise
        pullUp =
            Exercises.pullUp
    in
    { pullUp | id = Id.fromString name, name = name, substitutes = List.map (.id >> Substitute 1) substitutes }


toDoOf : Workout -> List String
toDoOf =
    Workout.exercises >> List.map .name
