module Today.DayName exposing (inText, title)

{-| How a day is called, seen from today. The year only comes with one of another year.
-}

import Date exposing (Date)


title : Date -> Date -> String
title =
    name { today = "Today", yesterday = "Yesterday", other = "EEEE d MMMM" }


inText : Date -> Date -> String
inText =
    name { today = "today", yesterday = "yesterday", other = "d MMMM" }


name : { today : String, yesterday : String, other : String } -> Date -> Date -> String
name names today date =
    if date == today then
        names.today

    else if Date.diff Date.Days date today == 1 then
        names.yesterday

    else if Date.year date == Date.year today then
        Date.format names.other date

    else
        Date.format (names.other ++ " y") date
