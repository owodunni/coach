module Workouts.FilterTest exposing (suite)

import Exercises.Equipment as Equipment
import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Workouts.Filter as Filter exposing (TimeLimit(..), init)
import Workouts.Workout as Workout


suite : Test
suite =
    Test.describe "Workouts.Filter"
        [ Test.fuzz2 Fuzzers.filter Fuzzers.workout "never asks for more time, equipment or company than you have" <|
            \chosen workout ->
                if Filter.matches chosen workout then
                    Expect.all
                        [ \() -> Workout.company workout |> Expect.equal chosen.company
                        , \() -> Workout.equipment workout |> List.filter (\item -> not (List.member item chosen.equipment)) |> Expect.equal []
                        , \() ->
                            case chosen.time of
                                Minutes minutes ->
                                    Workout.totalSeconds workout |> Expect.atMost (minutes * 60)

                                AnyTime ->
                                    Expect.pass
                        ]
                        ()

                else
                    Expect.pass
        , Test.fuzz2 (Fuzz.oneOfValues Equipment.all) Fuzzers.filter "toggling equipment twice changes nothing" <|
            \item chosen ->
                Filter.toggleEquipment item (Filter.toggleEquipment item chosen)
                    |> .equipment
                    |> List.map Equipment.name
                    |> List.sort
                    |> Expect.equal (List.sort (List.map Equipment.name chosen.equipment))
        , Test.fuzz (Fuzz.oneOfValues Equipment.all) "counts and describes only what you chose" <|
            \item ->
                Filter.toggleEquipment item { init | time = Minutes 10 }
                    |> Expect.all
                        [ Filter.choiceCount >> Expect.equal 2
                        , Filter.describe >> Expect.equal ("10 min · " ++ Equipment.name item ++ " · Just me")
                        ]
        , Test.test "starts out without a choice" <|
            \() ->
                ( Filter.choiceCount init, Filter.describe init )
                    |> Expect.equal ( 0, "Any time · No equipment · Just me" )
        ]
