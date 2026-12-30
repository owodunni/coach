module Exercises.PreferenceTest exposing (suite)

import Exercises.Library as Exercises
import Exercises.Preference as Preference
import Expect
import Fuzz
import Json.Decode as Decode
import Json.Encode as Encode
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Exercises.Preference"
        [ Test.fuzz (Fuzz.list (Fuzz.pair (Fuzz.oneOfValues (List.take 5 Exercises.all)) (Fuzz.oneOfValues [ Preference.Favourite, Preference.Avoided ]))) "each exercise is the same after a restart" <|
            \toggled ->
                let
                    preferences : Preference.Preferences
                    preferences =
                        List.foldl (\( { id }, preference ) -> Preference.toggle id preference) Preference.none toggled
                in
                Encode.encode 0 (Preference.encode preferences)
                    |> Decode.decodeString Preference.decoder
                    |> Result.map (\saved -> List.map (\{ id } -> Preference.chosenFor id saved) Exercises.all)
                    |> Expect.equal (Ok (List.map (\{ id } -> Preference.chosenFor id preferences) Exercises.all))
        , Test.test "reads what a later app may add" <|
            \() ->
                """{"favourites":[{"id":"run"}],"avoided":[{"id":"run","because":["shoulder"]}]}"""
                    |> Decode.decodeString Preference.decoder
                    |> Result.map (Preference.chosenFor Exercises.run.id)
                    |> Expect.equal (Ok (Just Preference.Avoided))
        ]
