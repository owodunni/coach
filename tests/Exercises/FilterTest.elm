module Exercises.FilterTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Filter as Filter exposing (Among(..), init)
import Exercises.Library
import Exercises.Zones exposing (Zone(..))
import Expect
import Preferences.Preference as Preference
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Exercises.Filter"
        [ Test.test "finds what uses any of the equipment, or none, for the zone" <|
            \() ->
                [ init
                , { init | equipment = [ Equipment.pullUpBar.id ] }
                , { init | noEquipment = True }
                , { init | equipment = [ Equipment.pullUpBar.id ], noEquipment = True }
                , { init | among = InZone Core, equipment = [ Equipment.pullUpBar.id ], noEquipment = True }
                ]
                    |> List.map
                        (\filter ->
                            [ Exercises.Library.pullUp, Exercises.Library.toesToBar, Exercises.Library.airSquat, Exercises.Library.kettlebellSwing ]
                                |> List.filter (Filter.matches Preference.none filter)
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
