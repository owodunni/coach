module Workouts.RemixTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import NonEmpty
import Test exposing (Test)
import Workouts.Attempt exposing (Change(..))
import Workouts.Library
import Workouts.Remix as Remix exposing (Outcome(..))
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
                    |> List.map (\edit -> Remix.editedTo (edit (NonEmpty.toList remix.blocks)) remix |> Maybe.map (.changes >> List.map Tuple.first))
                    |> Expect.equal [ Just [ 1 ], Just [] ]
        ]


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
