module Today.DayTest exposing (suite)

import Expect
import Fuzz exposing (Fuzzer)
import Test exposing (Test)
import Time
import Today.Day as Day


suite : Test
suite =
    Test.describe "Today.Day"
        [ Test.fuzz moment "24 hours later is the next day" <|
            \time ->
                dayAfter (24 * 60) time
                    |> Expect.equal (dayAfter 0 time + 1)
        , Test.test "the day changes at midnight where the user is" <|
            \() ->
                [ 23 * 60 - 1, 23 * 60 ]
                    |> List.map (\minutes -> Day.toInt (Day.fromTime (Time.customZone 60 []) (Time.millisToPosix (minutes * 60000))))
                    |> List.map (\day -> day - dayAfter 0 0)
                    |> Expect.equal [ 0, 1 ]
        ]


{-| In minutes since 1970, up to the year 2100.
-}
moment : Fuzzer Int
moment =
    Fuzz.intRange 0 (130 * 365 * 24 * 60)


dayAfter : Int -> Int -> Int
dayAfter later time =
    Time.millisToPosix ((time + later) * 60000)
        |> Day.fromTime Time.utc
        |> Day.toInt
