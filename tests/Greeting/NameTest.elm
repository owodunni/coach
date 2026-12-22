module Greeting.NameTest exposing (suite)

import Expect
import Fuzz
import Fuzzers
import Greeting.Name as Name
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Greeting.Name"
        [ Test.test "keeps the spaces inside a name" <|
            \() ->
                parsed " Ada  Lovelace "
                    |> Expect.equal (Just "Ada  Lovelace")
        , Test.fuzz Fuzzers.blank "blank input is no name" <|
            \input ->
                parsed input
                    |> Expect.equal Nothing
        , Test.fuzz (Fuzz.triple Fuzzers.blank Fuzzers.nameInput Fuzzers.blank) "blanks around the input make no difference" <|
            \( before, input, after ) ->
                parsed (before ++ input ++ after)
                    |> Expect.equal (parsed input)
        , Test.fuzz Fuzzers.nameInput "a name read back as input is the same name" <|
            \input ->
                parsed input
                    |> Maybe.andThen parsed
                    |> Expect.all
                        [ Expect.notEqual Nothing
                        , Expect.equal (parsed input)
                        ]
        ]


parsed : String -> Maybe String
parsed =
    Name.fromInput >> Maybe.map Name.toString
