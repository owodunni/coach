module Library.EntryTest exposing (suite)

import Exercises.Library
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
                    |> List.map (\{ title, topic } -> ( title, topic ))
                    |> Expect.equal [ ( "Air squats", Exercise ), ( "AMRAP", Word ), ( "Arch", Word ) ]
        , Test.fuzz3 blank (Fuzz.oneOfValues entries) blank "finds an entry by its title, in any case and with spaces around it" <|
            \before entry after ->
                Entry.search (before ++ String.toUpper entry.title ++ after) entries
                    |> List.member entry
                    |> Expect.equal True
        , Test.test "puts matches in the title first, each entry once, and leaves out the rest" <|
            \() ->
                [ exercise "Burpees" "A jump at the end", exercise "Jumping jacks" "Jump and clap", exercise "Plank" "Hold still", exercise "Box jumps" "Up" ]
                    |> Entry.search "jump"
                    |> List.map .title
                    |> Expect.equal [ "Jumping jacks", "Box jumps", "Burpees" ]
        ]


entries : List Entry
entries =
    Entry.all Exercises.Library.all Wiki.Library.contents


exercise : String -> String -> Entry
exercise title summary =
    Entry.from { title = title, summary = summary, topic = Exercise, route = Route.Library }


blank : Fuzzer String
blank =
    Fuzz.oneOfValues [ "", " ", "   " ]
