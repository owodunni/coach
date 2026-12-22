module Today.FilterTest exposing (suite)

import Exercises.Equipment as Equipment
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Test exposing (Test)
import Time
import Timer.Format as Format
import Today.Day as Day exposing (Day)
import Today.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Workout as Workout exposing (Company(..))


suite : Test
suite =
    Test.describe "Today.Filter"
        [ Test.fuzz3 day filter Fuzzers.entries "finds a workout exactly when one fits, and it is one that fits" <|
            \today chosen entries ->
                case Filter.workoutOfTheDay today chosen entries of
                    Just entry ->
                        Expect.equal True (List.member entry entries && Filter.matches chosen entry.workout)

                    Nothing ->
                        entries
                            |> List.filter (.workout >> Filter.matches chosen)
                            |> Expect.equal []
        , Test.fuzz2 filter Fuzzers.entries "goes through every workout that fits before repeating one" <|
            \chosen entries ->
                let
                    fitting : List String
                    fitting =
                        entries |> List.filter (.workout >> Filter.matches chosen) |> List.map .id
                in
                List.range 1 (List.length fitting)
                    |> List.filterMap (\number -> Filter.workoutOfTheDay (dayNumber number) chosen entries)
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


day : Fuzzer Day
day =
    Fuzz.intRange 0 50000 |> Fuzz.map dayNumber


dayNumber : Int -> Day
dayNumber number =
    Day.fromTime Time.utc (Time.millisToPosix (number * 24 * 60 * 60 * 1000))
