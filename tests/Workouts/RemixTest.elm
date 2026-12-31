module Workouts.RemixTest exposing (suite)

import ById
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Id
import NonEmpty
import Samples exposing (cindy)
import Test exposing (Test)
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Composer as Composer
import Workouts.Library
import Workouts.Remix as Remix exposing (Outcome(..))
import Workouts.Set as Set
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
                Remix.apply { newId = Id.fromString "own-2", findWorkout = always (Just cindy) } (Remix.changeExercises [] remix) remix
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
        , Test.test "a substitute takes the place of its exercise in the name, once every main block of that name has it" <|
            \() ->
                let
                    metcon : String -> Block
                    metcon name =
                        Samples.block name (Main Metcon) (Samples.amrap 60 [ Set.reps 10 Exercises.pushUp, Set.reps 10 Exercises.sitUp ])

                    warmUp : Block
                    warmUp =
                        Samples.block "Warm-up" WarmUp (Samples.amrap 60 [ Set.reps 10 Exercises.pushUp ])

                    pushUpsWith : Change -> Int -> ( Int, ( Exercise, Change ) )
                    pushUpsWith how number =
                        ( number, ( Exercises.pushUp, how ) )

                    nameWith : List Block -> List ( Int, ( Exercise, Change ) ) -> String
                    nameWith blocks changes =
                        Remix.nameOf (Workout.original (Samples.workout "Push-ups and sit-ups" ( warmUp, [ metcon "one", metcon "other" ] ))) changes blocks

                    prescribed : List Block
                    prescribed =
                        [ warmUp, metcon "one", metcon "other" ]

                    burpees : Change
                    burpees =
                        SubstituteWith 1 Exercises.burpee
                in
                [ nameWith prescribed (List.map (pushUpsWith burpees) [ 1, 2 ])
                , nameWith prescribed [ pushUpsWith burpees 1 ]
                , nameWith prescribed [ pushUpsWith burpees 0 ]
                , nameWith prescribed (List.map (pushUpsWith (Scale "slowly")) [ 1, 2 ])
                , nameWith prescribed (( 1, ( Exercises.sitUp, Lighter ) ) :: List.map (pushUpsWith burpees) [ 1, 2 ])
                , nameWith (prescribed ++ [ metcon "Sit-ups, then push-ups" ]) [ pushUpsWith burpees 3 ]
                , nameWith (List.drop 1 prescribed) (List.map (pushUpsWith burpees) [ 0, 1 ])
                ]
                    |> Expect.equal
                        [ "Burpees and sit-ups"
                        , "Push-ups and sit-ups with burpees"
                        , "Push-ups and sit-ups with burpees"
                        , "Push-ups and sit-ups with push-ups slowly"
                        , "Burpees and sit-ups with lighter sit-ups"
                        , "Push-ups and sit-ups + Sit-ups, then burpees"
                        , "Burpees and sit-ups without Warm-up"
                        ]
        , Test.test "finds a remix with the same changes, also under the name it got long ago" <|
            \() ->
                let
                    remix : Workout
                    remix =
                        change ( Exercises.pullUp, Just (SubstituteWith 1 Exercises.burpee) ) cindy

                    old : Workout
                    old =
                        { remix | id = Id.fromString "own-old", name = "Old name" }
                in
                Remix.twin [ change ( Exercises.pushUp, Just Lighter ) cindy, old, remix ] remix |> Expect.equal (Just old)
        , Test.fuzz (Fuzz.pair (Fuzz.listOfLengthBetween 0 3 someChange) (Fuzz.oneOfValues Workouts.Library.blocks)) "adding a block and removing it changes nothing, and the changes stay with their block" <|
            \( steps, block ) ->
                let
                    remix : Workout
                    remix =
                        List.foldl change cindy (steps ++ [ ( Exercises.pushUp, Just (Scale "slowly") ) ])

                    outcomeOf : Workout -> Maybe Remix.Edit -> Maybe Outcome
                    outcomeOf workout =
                        Maybe.map (\edit -> Remix.apply { newId = Id.fromString "own-2", findWorkout = always (Just cindy) } edit workout)
                in
                case Remix.addBlock block remix |> outcomeOf remix of
                    Just (Saved added) ->
                        let
                            place : Int
                            place =
                                Workout.placeFor block (NonEmpty.toList remix.blocks)
                        in
                        Expect.all
                            [ \_ -> Remix.removeBlock place added |> outcomeOf added |> Expect.equal (Just (Saved remix))
                            , \_ -> Workout.changes added |> List.map Tuple.first |> List.member place |> Expect.equal False
                            ]
                            ()

                    _ ->
                        Expect.fail "Adding a block should save a remix."
        , Test.test "a remix is named after its blocks too" <|
            \() ->
                [ ById.find (Id.fromString "jacks-and-squats") Workouts.Library.blocks |> Maybe.andThen (\block -> Remix.addBlock block cindy) |> Maybe.map (\edit -> ( edit, cindy ))
                , Remix.removeBlock 0 Workouts.Library.heavyFives |> Maybe.map (\edit -> ( edit, Workouts.Library.heavyFives ))
                ]
                    |> List.map (Maybe.map (\( edit, workout ) -> Remix.apply { newId = Id.fromString "own-1", findWorkout = always Nothing } edit workout |> nameOf))
                    |> Expect.equal [ Just "Cindy + Jacks and squats", Just "Heavy fives without Jacks and squats" ]
        , Test.test "a composed workout without a main block loses its name, and many added blocks are counted" <|
            \() ->
                let
                    addAll : List Block -> Workout -> Workout
                    addAll blocks workout =
                        List.foldl
                            (\block before ->
                                case Remix.addBlock block before |> Maybe.map (\edit -> Remix.apply { newId = Id.fromString "own-1", findWorkout = always Nothing } edit before) of
                                    Just (Saved added) ->
                                        added

                                    _ ->
                                        before
                            )
                            workout
                            blocks
                in
                [ Composer.find (Id.fromString "_heavy-deadlifts_burpee-engine") { exercises = Exercises.all, blocks = Workouts.Library.blocks }
                    |> Maybe.andThen (\composed -> Remix.removeBlock 1 composed |> Maybe.map (\edit -> Remix.apply { newId = Id.fromString "own-1", findWorkout = always Nothing } edit composed |> nameOf))
                , Just (addAll (List.take 3 Workouts.Library.blocks) cindy).name
                ]
                    |> Expect.equal [ Just "Heavy deadlifts", Just "Cindy + 3 blocks" ]
        , Test.test "a remix needs what its substitutes need, and not what they replace" <|
            \() ->
                change ( Exercises.pullUp, Just (SubstituteWith 1 Exercises.kettlebellSwing) ) cindy
                    |> Workout.equipment
                    |> List.map .name
                    |> Expect.equal [ "Kettlebell" ]
        ]


nameOf : Outcome -> String
nameOf outcome =
    case outcome of
        Saved { name } ->
            name

        _ ->
            ""


someChange : Fuzzer ( Exercise, Maybe Change )
someChange =
    Fuzz.pair
        (Fuzz.oneOfValues [ Exercises.pullUp, Exercises.pushUp, Exercises.airSquat ])
        (Fuzz.maybe (Fuzz.oneOfValues [ Scale "slowly", SubstituteWith 2 Exercises.burpee ]))


change : ( Exercise, Maybe Change ) -> Workout -> Workout
change ( exercise, chosen ) workout =
    case Remix.apply { newId = Id.fromString "own-1", findWorkout = always (Just cindy) } (Remix.changeExercises (Remix.set 0 exercise chosen (Workout.changes workout)) workout) workout of
        Saved remix ->
            remix

        BackTo _ ->
            cindy

        Unchanged ->
            workout
