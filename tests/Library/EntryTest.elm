module Library.EntryTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Library.Entry as Entry exposing (Entry, Topic(..))
import Preferences.Preference as Preference exposing (Preference(..), Preferences)
import Route
import Test exposing (Test)
import Wiki.Contents exposing (Contents)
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
        , Test.test "favourites come first, but after a better match, and what you avoid stays in its place" <|
            \() ->
                let
                    wiki : Contents
                    wiki =
                        Wiki.Library.contents

                    preferences : Preferences
                    preferences =
                        Preference.none
                            |> Preference.toggle (Preference.forExercise Exercises.thruster.id) Favourite
                            |> Preference.toggle (Preference.forExercise Exercises.gobletSquat.id) Favourite
                            |> Preference.toggle (Preference.forExercise Exercises.airSquat.id) Avoided

                    ordered : List Entry
                    ordered =
                        Entry.all [ Exercises.airSquat, Exercises.burpee, Exercises.gobletSquat, Exercises.thruster ] { wiki | sections = [] }
                            |> Preference.favouritesFirst preferences Entry.subject
                in
                [ ordered, Entry.search "squat" ordered ]
                    |> List.map (List.map .title)
                    |> Expect.equal [ [ "Goblet squats", "Thrusters", "Air squats", "Burpees" ], [ "Goblet squats", "Air squats", "Thrusters" ] ]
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
