module Today.Day exposing (Day, fromTime, toInt)

import Time exposing (Month(..))


{-| A calendar day where the user is.
-}
type Day
    = Day Int


{-| Counts days from the calendar date, because a `Time.Zone` does not tell its
offset. A year is taken to start in March, so that the leap day comes last.
-}
fromTime : Time.Zone -> Time.Posix -> Day
fromTime zone time =
    let
        month : Int
        month =
            monthsSinceMarch (Time.toMonth zone time)

        year : Int
        year =
            if month >= 10 then
                Time.toYear zone time - 1

            else
                Time.toYear zone time
    in
    Day (365 * year + year // 4 - year // 100 + year // 400 + (153 * month + 2) // 5 + Time.toDay zone time)


{-| One more than the day before.
-}
toInt : Day -> Int
toInt (Day number) =
    number


monthsSinceMarch : Month -> Int
monthsSinceMarch month =
    case month of
        Mar ->
            0

        Apr ->
            1

        May ->
            2

        Jun ->
            3

        Jul ->
            4

        Aug ->
            5

        Sep ->
            6

        Oct ->
            7

        Nov ->
            8

        Dec ->
            9

        Jan ->
            10

        Feb ->
            11
