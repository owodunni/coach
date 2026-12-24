module Workouts.FilterTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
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
                        , \() -> Workout.equipment workout |> List.filter (\{ id } -> not (List.member id chosen.equipment)) |> Expect.equal []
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
        , Test.fuzz2 (Fuzz.oneOfValues Equipment.all) Fuzzers.filter "equipment you do not have any more leaves the rest, and nothing is there twice" <|
            \{ id } chosen ->
                chosen
                    |> Filter.setEquipment [ id ] True
                    |> Filter.setEquipment [ id ] True
                    |> Expect.all
                        [ .equipment >> List.filter ((==) id) >> Expect.equal [ id ]
                        , Filter.setEquipment [ id ] False >> .equipment >> Expect.equal (List.filter ((/=) id) chosen.equipment)
                        ]
        , Test.fuzz (Fuzz.oneOfValues Equipment.all) "counts and describes only what you chose" <|
            \item ->
                Filter.setEquipment [ item.id, "gone" ] True { init | time = Minutes 10 }
                    |> Expect.all
                        [ Filter.choiceCount Equipment.all >> Expect.equal 2
                        , Filter.describe Equipment.all >> Expect.equal ("10 min · " ++ item.name ++ " · Just me")
                        ]
        , Test.test "only counts the equipment when there is much of it" <|
            \() ->
                Filter.setEquipment (List.map .id Equipment.all) True init
                    |> Filter.describe Equipment.all
                    |> Expect.equal ("Any time · " ++ String.fromInt (List.length Equipment.all) ++ " pieces of equipment · Just me")
        , Test.test "starts out without a choice" <|
            \() ->
                ( Filter.choiceCount Equipment.all init, Filter.describe Equipment.all init )
                    |> Expect.equal ( 0, "Any time · No equipment · Just me" )
        ]
