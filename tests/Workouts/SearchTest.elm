module Workouts.SearchTest exposing (suite)

import Expect
import Fuzz
import Test exposing (Test)
import Workouts.Library as Library
import Workouts.Search as Search


suite : Test
suite =
    Test.describe "Workouts.Search"
        [ Test.test "finds a workout by its name, format, equipment and exercises" <|
            \() ->
                [ "fran", "3 rounds for time", "barbell", "thruster" ]
                    |> List.filter (\text -> not (List.member "Fran" (namesFor text)))
                    |> Expect.equal []
        , Test.fuzz (Fuzz.oneOfValues [ "Fran", "AMRAP", "Burpees", "xyz" ]) "ignores case and the spaces around" <|
            \text ->
                namesFor ("  " ++ String.toUpper text ++ " ")
                    |> Expect.equal (namesFor (String.toLower text))
        , Test.fuzz (Fuzz.oneOfValues [ "", "   " ]) "an empty search finds everything" <|
            \text ->
                namesFor text |> Expect.equal (List.map .name Library.all)
        , Test.test "finds nothing for what no workout has" <|
            \() ->
                namesFor "xyz" |> Expect.equal []
        ]


namesFor : String -> List String
namesFor text =
    Library.all |> List.filter (Search.matches text) |> List.map .name
