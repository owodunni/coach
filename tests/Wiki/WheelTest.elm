module Wiki.WheelTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Preferences.Preference as Preference exposing (Preference(..), Subject)
import Test exposing (Test)
import Wiki.Wheel as Wheel exposing (Step(..))
import Workouts.Library as Library


suite : Test
suite =
    Test.describe "Wiki.Wheel"
        [ Test.test "the example has fewer places left after each step, and several to choose from in the end" <|
            \() ->
                let
                    left : Step -> Int
                    left step =
                        Wheel.start () |> Wheel.places |> List.filter (Wheel.waitsAt step >> not) |> List.length

                    amounts : List Int
                    amounts =
                        List.map left [ WhatFits, NotLikeYesterday, NotInSevenDays, SomethingElse ]
                in
                Expect.all
                    [ \() -> List.map2 (>) amounts (List.drop 1 amounts) |> Expect.equal [ True, True, True ]
                    , \() -> Wheel.start () |> Wheel.goTo ByChance |> Wheel.places |> List.length |> Expect.atLeast 3
                    ]
                    ()
        , Test.test "avoiding the block of the example takes more off the wheel than avoiding the workout, and the exercise gets a substitute" <|
            \() ->
                let
                    changes : Subject -> List ( String, Maybe String )
                    changes subject =
                        Wheel.start ()
                            |> Wheel.toggle subject Avoided
                            |> Wheel.changedByAvoiding
                            |> List.map (\{ before, after } -> ( before.name, Maybe.map .name after ))
                in
                Expect.all
                    [ \() -> changes (Preference.forWorkout (Library.alone Library.dumbbellDevil).id) |> Expect.equal [ ( "Dumbbell devil", Nothing ) ]
                    , \() -> changes (Preference.forBlock Library.dumbbellDevil.id) |> List.length |> Expect.atLeast 2
                    , \() ->
                        changes (Preference.forExercise Exercises.dumbbellSnatch.id)
                            |> Expect.equal
                                [ ( "Dumbbell devil", Just "Dumbbell devil with kettlebell swings" )
                                , ( "Grace with dumbbell snatches", Nothing )
                                , ( "Dumbbell devil with burpees", Just "Dumbbell devil with kettlebell swings" )
                                ]
                    ]
                    ()
        ]
