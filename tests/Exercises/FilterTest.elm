module Exercises.FilterTest exposing (suite)

import Exercises.Filter as Filter exposing (init)
import Exercises.Library
import Exercises.Zones exposing (Zone(..))
import Expect
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Exercises.Filter"
        [ Test.test "finds what uses any of the equipment, or none, for the zone" <|
            \() ->
                [ init
                , { init | equipment = [ "pull-up-bar" ] }
                , { init | noEquipment = True }
                , { init | equipment = [ "pull-up-bar" ], noEquipment = True }
                , { zone = Just Core, equipment = [ "pull-up-bar" ], noEquipment = True }
                ]
                    |> List.map
                        (\filter ->
                            [ Exercises.Library.pullUp, Exercises.Library.toesToBar, Exercises.Library.airSquat, Exercises.Library.kettlebellSwing ]
                                |> List.filter (Filter.matches filter)
                                |> List.map .name
                        )
                    |> Expect.equal
                        [ [ "Pull-ups", "Toes-to-bar", "Air squats", "Kettlebell swings" ]
                        , [ "Pull-ups", "Toes-to-bar" ]
                        , [ "Air squats" ]
                        , [ "Pull-ups", "Toes-to-bar", "Air squats" ]
                        , [ "Toes-to-bar" ]
                        ]
        ]
