module Today.FilterTest exposing (suite)

import Date exposing (Date)
import Exercises.Equipment as Equipment
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Test exposing (Test)
import Timer.Format as Format
import Today.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Workout as Workout exposing (Company(..))


suite : Test
suite =
    Test.describe "Today.Filter"
        [ Test.fuzz3 date filter Fuzzers.workouts "finds a workout exactly when one fits, and it is one that fits" <|
            \today chosen workouts ->
                case Filter.workoutOfTheDay today chosen workouts of
                    Just workout ->
                        Expect.equal True (List.member workout workouts && Filter.matches chosen workout)

                    Nothing ->
                        workouts
                            |> List.filter (Filter.matches chosen)
                            |> Expect.equal []
        , Test.fuzz2 filter Fuzzers.workouts "goes through every workout that fits before repeating one" <|
            \chosen workouts ->
                let
                    fitting : List String
                    fitting =
                        workouts |> List.filter (Filter.matches chosen) |> List.map .id
                in
                List.range 1 (List.length fitting)
                    |> List.filterMap (\number -> Filter.workoutOfTheDay (Date.fromRataDie number) chosen workouts)
                    |> List.map .id
                    |> List.sort
                    |> Expect.equal (List.sort fitting)
        , Test.fuzz2 filter Fuzzers.workout "never asks for more time, equipment or company than you have" <|
            \chosen workout ->
                if Filter.matches chosen workout then
                    Expect.all
                        [ \() -> workout.company |> Expect.equal chosen.company
                        , \() -> Workout.equipment workout |> List.filter (\item -> not (List.member item chosen.equipment)) |> Expect.equal []
                        , \() ->
                            case chosen.time of
                                Minutes minutes ->
                                    Format.totalSeconds workout.format |> Expect.atMost (minutes * 60)

                                AnyTime ->
                                    Expect.pass
                        ]
                        ()

                else
                    Expect.pass
        , Test.fuzz2 (Fuzz.oneOfValues Equipment.all) filter "toggling equipment twice changes nothing" <|
            \item chosen ->
                Filter.toggleEquipment item (Filter.toggleEquipment item chosen)
                    |> .equipment
                    |> List.map Equipment.name
                    |> List.sort
                    |> Expect.equal (List.sort (List.map Equipment.name chosen.equipment))
        ]


filter : Fuzzer Filter
filter =
    Fuzz.map3 Filter
        (Fuzz.oneOfValues [ AnyTime, Minutes 10, Minutes 20, Minutes 30 ])
        (Equipment.all
            |> List.map (\item -> Fuzz.maybe (Fuzz.constant item))
            |> Fuzz.sequence
            |> Fuzz.map (List.filterMap identity)
        )
        (Fuzz.oneOfValues [ Solo, WithPartner ])


date : Fuzzer Date
date =
    Fuzz.intRange 700000 800000 |> Fuzz.map Date.fromRataDie
