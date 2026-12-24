module Settings.LookTest exposing (suite)

import Expect
import Fuzz exposing (Fuzzer)
import Settings.Look as Look exposing (Look)
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Settings.Look"
        [ Test.fuzz look "reads back what it saved" <|
            \chosen ->
                Look.fromIds
                    { appearance = Just (Look.appearanceId chosen.appearance)
                    , theme = Just (Look.themeId chosen.theme)
                    }
                    |> Expect.equal chosen
        , Test.test "follows the system in green until you choose" <|
            \_ ->
                Look.fromIds { appearance = Nothing, theme = Nothing }
                    |> Expect.equal firstLook
        , Test.test "does not mind what it does not know" <|
            \_ ->
                Look.fromIds { appearance = Just "sepia", theme = Just "" }
                    |> Expect.equal firstLook
        ]


look : Fuzzer Look
look =
    Fuzz.map2 Look
        (Fuzz.oneOfValues Look.appearances)
        (Fuzz.oneOfValues Look.themes)


firstLook : Look
firstLook =
    { appearance = Look.FollowSystem, theme = Look.Green }
