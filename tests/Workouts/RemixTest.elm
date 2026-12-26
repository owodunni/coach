module Workouts.RemixTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block)
import Workouts.Library
import Workouts.Prescription exposing (Prescription, Round)
import Workouts.Remix as Remix exposing (Outcome(..))
import Workouts.Set exposing (Target(..))
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Remix"
        [ Test.fuzz (Fuzz.listOfLengthBetween 1 6 someChange) "changing everything back leads back to the original, whatever you did before" <|
            \steps ->
                let
                    remix : Workout
                    remix =
                        List.foldl change cindy (steps ++ [ ( Exercises.pushUp, Just (Scale "on your knees") ) ])
                in
                Remix.apply { newId = "own-2", findWorkout = always (Just cindy) } [] remix
                    |> Expect.equal (BackTo { original = cindy.id })
        , Test.test "a remix is named after its changes, for as long as you do not name it" <|
            \() ->
                let
                    withBurpees : Workout
                    withBurpees =
                        change ( Exercises.pullUp, Just (SubstituteWith 1 Exercises.burpee) ) cindy
                in
                [ withBurpees
                , change ( Exercises.pushUp, Just (Scale "on your knees") ) withBurpees
                , change ( Exercises.pushUp, Just (Scale "on your knees") ) { withBurpees | name = "Mine" }
                ]
                    |> List.map .name
                    |> Expect.equal [ "Cindy with burpees", "Cindy with burpees and push-ups on your knees", "Mine" ]
        , Test.test "one with other blocks than its original stays when you undo the last change" <|
            \() ->
                change ( Exercises.pushUp, Just (Scale "on your knees") ) cindy
                    |> (\remix -> { remix | blocks = Workouts.Library.heavyFives.blocks })
                    |> Remix.apply { newId = "own-2", findWorkout = always (Just cindy) } []
                    |> (\outcome ->
                            case outcome of
                                Saved { id } ->
                                    id
                                        |> Expect.equal "own-1"

                                _ ->
                                    Expect.fail "It is not saved."
                       )
        , Test.test "a remix needs what its substitutes need, and not what they replace" <|
            \() ->
                change ( Exercises.pullUp, Just (SubstituteWith 1 Exercises.kettlebellSwing) ) cindy
                    |> Workout.equipment
                    |> List.map .name
                    |> Expect.equal [ "Kettlebell" ]
        , Test.test "a change stays with its block when you move it in the editor, and goes with it" <|
            \() ->
                let
                    remix : Workout
                    remix =
                        { heavyFives | remix = Just { original = { id = heavyFives.id, name = heavyFives.name }, changes = [ ( 2, ( Exercises.deadlift, Scale "lighter" ) ) ] } }
                in
                [ List.drop 1, List.take 2 ]
                    |> List.map (\cut -> Remix.fromEditor remix (cut (NonEmpty.toList (Workout.blocksToDo remix))) |> Maybe.map (Remix.changes >> List.map Tuple.first))
                    |> Expect.equal [ Just [ 1 ], Just [] ]
        , Test.fuzz (Fuzz.list someChange) "saving what is in the editor as it is changes nothing" <|
            \choices ->
                let
                    workout : Workout
                    workout =
                        List.foldl change cindy choices
                in
                edit identity workout |> Expect.equal (Just Unchanged)
        , Test.fuzz (Fuzz.pair (Fuzz.list someChange) (Fuzz.intRange 1 19)) "a remix that you edit is gone when it is as prescribed again" <|
            \( choices, minutes ) ->
                List.foldl change cindy choices
                    |> edit (withMinutes minutes)
                    |> Maybe.andThen
                        (\outcome ->
                            case outcome of
                                Saved remix ->
                                    edit (\_ -> cindy.blocks) { remix | name = cindy.name }

                                _ ->
                                    Nothing
                        )
                    |> Expect.equal (Just (BackTo { original = "cindy" }))
        , Test.test "a block that you edit in a remix keeps its id, and what it was" <|
            \() ->
                [ 10, 12 ]
                    |> List.foldl
                        (\minutes workout ->
                            case edit (withMinutes minutes) workout of
                                Just (Saved remix) ->
                                    remix

                                _ ->
                                    workout
                        )
                        cindy
                    |> .blocks
                    |> NonEmpty.toList
                    |> List.map (\{ id, remixOf } -> ( id, remixOf ))
                    |> Expect.equal [ ( "own-1-1", Just "cindy" ) ]
        , Test.test "the name says what is different" <|
            \() ->
                [ withMinutes 15 cindy.blocks
                , withRound (List.drop 1)
                , withRound (List.map (\set -> { set | target = Reps 3 }))
                , withRound (List.map (\set -> { set | options = ( Exercises.burpee, [] ) }))
                ]
                    |> List.map (\blocks -> Remix.nameOf cindy { cindy | blocks = blocks })
                    |> Expect.equal [ "Cindy in 15 min", "Cindy without pull-ups", "Cindy with other repetitions", "Cindy with burpees" ]
        ]


edit : (NonEmpty Block -> NonEmpty Block) -> Workout -> Maybe Remix.Outcome
edit toBlocks workout =
    Workout.blocksToDo workout
        |> toBlocks
        |> NonEmpty.toList
        |> Remix.fromEditor workout
        |> Maybe.map
            (Remix.save
                { id = "own-1"
                , before = Just workout
                , findWorkout = always (Just cindy)
                , findBlock = \id -> List.filter (.id >> (==) id) (NonEmpty.toList cindy.blocks) |> List.head
                }
            )


withMinutes : Int -> NonEmpty Block -> NonEmpty Block
withMinutes minutes =
    withPrescription (\prescription -> { prescription | format = Amrap { seconds = minutes * 60 } })


withRound : (Round -> Round) -> NonEmpty Block
withRound changeRound =
    withPrescription (\prescription -> { prescription | rounds = NonEmpty.map changeRound prescription.rounds }) cindy.blocks


withPrescription : (Prescription -> Prescription) -> NonEmpty Block -> NonEmpty Block
withPrescription changePrescription =
    NonEmpty.map (\block -> { block | prescription = changePrescription block.prescription })


someChange : Fuzzer ( Exercise, Maybe Change )
someChange =
    Fuzz.pair
        (Fuzz.oneOfValues [ Exercises.pullUp, Exercises.pushUp, Exercises.airSquat ])
        (Fuzz.maybe (Fuzz.oneOfValues [ Scale "slowly", SubstituteWith 2 Exercises.burpee ]))


change : ( Exercise, Maybe Change ) -> Workout -> Workout
change ( exercise, chosen ) workout =
    case Remix.apply { newId = "own-1", findWorkout = always (Just cindy) } (Remix.set 0 exercise chosen (Remix.changes workout)) workout of
        Saved remix ->
            remix

        BackTo _ ->
            cindy

        Unchanged ->
            workout


cindy : Workout
cindy =
    Workouts.Library.all |> List.filter (.id >> (==) "cindy") |> List.head |> Maybe.withDefault heavyFives


heavyFives : Workout
heavyFives =
    Workouts.Library.heavyFives
