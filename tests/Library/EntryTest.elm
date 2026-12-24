module Library.EntryTest exposing (suite)

import Exercises.Library
import Expect
import Fuzz exposing (Fuzzer)
import Library.Entry as Entry exposing (Entry, Topic(..))
import Route
import Set
import Test exposing (Test)
import Wiki.Examples
import Wiki.Library


suite : Test
suite =
    Test.describe "Library.Entry"
        [ Test.test "has every exercise and every word" <|
            \() ->
                entries
                    |> List.map (.route >> Route.toHref)
                    |> Set.fromList
                    |> Expect.equal
                        (Set.fromList
                            (List.map (.id >> Route.Exercise >> Route.toHref) Exercises.Library.all
                                ++ List.map (.id >> Route.Article >> Route.toHref) Wiki.Library.all
                            )
                        )
        , Test.test "mixes them in alphabetical order, whatever their case" <|
            \() ->
                entries
                    |> List.take 3
                    |> List.map (\{ title, topic } -> ( title, topic ))
                    |> Expect.equal [ ( "Air squats", Exercise ), ( "AMRAP", Word ), ( "Athlete", Word ) ]
        , Test.fuzz blank "finds everything, in order, before you type a word" <|
            \query ->
                Entry.search query entries |> Expect.equal entries
        , Test.fuzz3 blank (Fuzz.oneOfValues entries) blank "finds an entry by its title, in any case and with spaces around it" <|
            \before entry after ->
                Entry.search (before ++ String.toUpper entry.title ++ after) entries
                    |> List.member entry
                    |> Expect.equal True
        , Test.fuzz (Fuzz.oneOfValues entries) "finds an entry by its summary" <|
            \entry ->
                Entry.search entry.summary entries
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
    Entry.all { introduction = Wiki.Examples.introduction, sections = Wiki.Library.sections, exercises = Exercises.Library.all }


exercise : String -> String -> Entry
exercise title summary =
    { title = title, summary = summary, topic = Exercise, route = Route.Library }


blank : Fuzzer String
blank =
    Fuzz.oneOfValues [ "", " ", "   " ]
