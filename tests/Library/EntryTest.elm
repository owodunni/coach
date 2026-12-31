module Library.EntryTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Library.Entry as Entry exposing (Entry, Topic(..))
import Route
import Test exposing (Test)
import Wiki.Library


suite : Test
suite =
    Test.describe "Library.Entry"
        [ Test.test "mixes them in alphabetical order, whatever their case" <|
            \() ->
                entries
                    |> List.take 3
                    |> List.map .title
                    |> Expect.equal [ "Abs", "Air squats", "AMRAP" ]
        , Test.fuzz3 blank (Fuzz.oneOfValues entries) blank "finds an entry by its title, in any case and with spaces around it" <|
            \before found after ->
                Entry.search (before ++ String.toUpper found.title ++ after) entries
                    |> List.member found
                    |> Expect.equal True
        , Test.test "puts matches in the title first, each entry once, and leaves out the rest" <|
            \() ->
                [ entry "Burpees" "A jump at the end", entry "Jumping jacks" "Jump and clap", entry "Plank" "Hold still", entry "Box jumps" "Up" ]
                    |> Entry.search "jump"
                    |> List.map .title
                    |> Expect.equal [ "Jumping jacks", "Box jumps", "Burpees" ]
        ]


entries : List Entry
entries =
    Entry.all Exercises.all Wiki.Library.contents


entry : String -> String -> Entry
entry title summary =
    { title = title, summary = summary, topic = Word, route = Route.Library }


blank : Fuzzer String
blank =
    Fuzz.oneOfValues [ "", " ", "   " ]
