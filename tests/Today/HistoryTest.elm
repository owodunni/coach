module Today.HistoryTest exposing (suite)

import Date exposing (Date)
import Expect
import Fuzz exposing (Fuzzer)
import Json.Decode as Decode
import Test exposing (Test)
import Today.History as History exposing (History)
import Workouts.Library as Workouts
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.History"
        [ Test.fuzz history "is the same after a restart" <|
            \saved ->
                History.encode saved
                    |> Decode.decodeValue History.decoder
                    |> Expect.equal (Ok saved)
        , Test.fuzz3 history day workout "what happens today does not change the days before" <|
            \saved date new ->
                saved
                    |> History.recommend date new
                    |> History.finish date new
                    |> History.before date
                    |> Expect.equal (History.before date saved)
        , Test.fuzz history "has every day once, the newest first, also when the date went back" <|
            \saved ->
                let
                    days : List Int
                    days =
                        History.before (Date.fromRataDie 100) saved |> List.map (.date >> Date.toRataDie)
                in
                List.map2 (-) days (List.drop 1 days)
                    |> List.filter (\difference -> difference <= 0)
                    |> Expect.equal []
        , Test.test "a day keeps the last workout you got, and all you did" <|
            \() ->
                History.none
                    |> History.recommend today (named "a")
                    |> History.recommend today (named "b")
                    |> History.finish today (named "c")
                    |> History.finish today (named "c")
                    |> History.on today
                    |> Expect.equal [ { id = "b", name = "b", isDone = False }, { id = "c", name = "c", isDone = True } ]
        , Test.test "another workout does not replace the one you did" <|
            \() ->
                History.none
                    |> History.recommend today (named "a")
                    |> History.finish today (named "a")
                    |> History.recommend today (named "b")
                    |> History.on today
                    |> Expect.equal [ { id = "a", name = "a", isDone = True } ]
        ]


today : Date
today =
    Date.fromRataDie 5


named : String -> Workout
named id =
    { id = id, name = id, blocks = Workouts.heavyFives.blocks, video = Nothing, sources = [], remix = Nothing }


workout : Fuzzer Workout
workout =
    Fuzz.oneOfValues [ named "a", named "b", named "c" ]


day : Fuzzer Date
day =
    Fuzz.intRange 1 6 |> Fuzz.map Date.fromRataDie


history : Fuzzer History
history =
    Fuzz.map3 identity
        (Fuzz.oneOfValues [ History.recommend, History.finish ])
        day
        workout
        |> Fuzz.listOfLengthBetween 0 12
        |> Fuzz.map (List.foldl (<|) History.none)
