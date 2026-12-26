module Workouts.RemixTest exposing (suite)

import ById
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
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
        , Test.test "a remix is named after its changes" <|
            \() ->
                let
                    withBurpees : Workout
                    withBurpees =
                        change ( Exercises.pullUp, Just (SubstituteWith 1 Exercises.burpee) ) cindy
                in
                [ withBurpees
                , change ( Exercises.pushUp, Just (Scale "on your knees") ) withBurpees
                ]
                    |> List.map .name
                    |> Expect.equal [ "Cindy with burpees", "Cindy with burpees and push-ups on your knees" ]
        , Test.test "a remix needs what its substitutes need, and not what they replace" <|
            \() ->
                change ( Exercises.pullUp, Just (SubstituteWith 1 Exercises.kettlebellSwing) ) cindy
                    |> Workout.equipment
                    |> List.map .name
                    |> Expect.equal [ "Kettlebell" ]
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
    Workouts.Library.all |> ById.find "cindy" |> Maybe.withDefault heavyFives


heavyFives : Workout
heavyFives =
    Workouts.Library.heavyFives
