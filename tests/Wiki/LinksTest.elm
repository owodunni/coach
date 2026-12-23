module Wiki.LinksTest exposing (suite)

import Expect
import Fuzz exposing (Fuzzer)
import Test exposing (Test)
import Wiki.Links as Links exposing (Links, Piece(..))


suite : Test
suite =
    Test.describe "Wiki.Links"
        [ Test.fuzz text "leaves the text as it was" <|
            \words ->
                Links.addTo words links
                    |> List.map
                        (\piece ->
                            case piece of
                                Text plain ->
                                    plain

                                Link mention _ ->
                                    mention
                        )
                    |> String.concat
                    |> Expect.equal words
        , Test.test "prefers the longest name, in any case, one or many" <|
            \() ->
                Links.addTo "Main blocks, a block" links
                    |> Expect.equal [ Link "Main blocks" "main", Text ", a ", Link "block" "block" ]
        , Test.test "links only the first mention" <|
            \() ->
                Links.addTo "Set, sets" links
                    |> Expect.equal [ Link "Set" "set", Text ", sets" ]
        , Test.test "does not find a shorter name in one that is not linked" <|
            \() ->
                Links.addTo "Main block, block" (Links.without "main" links)
                    |> Expect.equal [ Text "Main block, ", Link "block" "block" ]
        , Test.test "does not look inside other words" <|
            \() ->
                Links.addTo "reset, settle, un-set, set-up" links
                    |> Expect.equal [ Text "reset, settle, un-set, set-up" ]
        ]


links : Links String
links =
    Links.fromNames [ ( "Block", "block" ), ( "Main block", "main" ), ( "Set", "set" ), ( "Push-ups", "push-up" ) ]


text : Fuzzer String
text =
    Fuzz.oneOf [ Fuzz.oneOfValues [ "set", "Sets", "block", "main", "push-up", " ", ", ", "-", "s", "é" ], Fuzz.string ]
        |> Fuzz.list
        |> Fuzz.map String.concat
