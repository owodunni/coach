module Wiki.WheelTest exposing (suite)

import Expect
import Test exposing (Test)
import Wiki.Wheel as Wheel exposing (Step(..))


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
        ]
