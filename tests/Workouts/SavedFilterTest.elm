module Workouts.SavedFilterTest exposing (suite)

import Expect
import Fuzz
import Fuzzers
import Json.Decode as Decode
import Json.Encode as Encode
import Test exposing (Test)
import Workouts.SavedFilter as SavedFilter


suite : Test
suite =
    Test.describe "Workouts.SavedFilter"
        [ Test.fuzz2 (Fuzz.maybe Fuzzers.filter) Fuzzers.favourites "is the same after a restart" <|
            \filter favourites ->
                SavedFilter.encode { filter = filter, favourites = favourites }
                    |> Encode.encode 0
                    |> Decode.decodeString SavedFilter.decoder
                    |> Expect.equal (Ok { filter = filter, favourites = favourites })
        ]
