module Workouts.SavedFilterTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Fuzzers
import Json.Decode as Decode
import Json.Encode as Encode
import Test exposing (Test)
import Workouts.Filter as Filter exposing (Setting(..), Time(..), init)
import Workouts.SavedFilter as SavedFilter


suite : Test
suite =
    Test.describe "Workouts.SavedFilter"
        [ Test.fuzz2 (Fuzz.oneOf [ Fuzz.map On Fuzzers.filter, Fuzz.map (On >> Filter.turnOff) Fuzzers.filter ]) Fuzzers.favourites "is the same after a restart" <|
            \setting favourites ->
                SavedFilter.encode { setting = setting, favourites = favourites }
                    |> Encode.encode 0
                    |> Decode.decodeString SavedFilter.decoder
                    |> Expect.equal (Ok { setting = setting, favourites = favourites })
        , Test.test "reads what older apps saved" <|
            \() ->
                [ """{"filter":null,"favourites":[]}"""
                , """{"filter":{"minutes":null,"minutesOrMore":45,"equipment":["barbell"],"company":"solo"},"favourites":[]}"""
                , """{"filter":{"minutes":60,"equipment":[],"company":"solo"},"favourites":[]}"""
                , """{"filter":{"minutes":null,"equipment":[],"company":"solo"},"favourites":[]}"""
                ]
                    |> List.map (Decode.decodeString SavedFilter.decoder >> Result.map .setting)
                    |> Expect.equal
                        [ Ok (Off { equipment = [] })
                        , Ok (On { init | times = [ HourOrMore ], equipment = [ Equipment.barbell.id ] })
                        , Ok (On { init | times = [ UpTo 45 ] })
                        , Ok (On init)
                        ]
        ]
