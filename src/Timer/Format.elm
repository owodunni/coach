module Timer.Format exposing (Format(..), athleteEndsRounds, clockTime, describe, describeRounds, explain, fixedRoundCount, highestRoundCount, name, tabata, timeNeeded, totalSeconds, withAtLeast)

{-| Every number is at least 1.
-}


type Format
    = ForTime { rounds : Int, capSeconds : Int }
    | Amrap { seconds : Int }
    | RoundsWithRest { rounds : Int, restSeconds : Int, capSeconds : Int }
    | Emom { rounds : Int, everySeconds : Int }
    | Intervals { rounds : Int, workSeconds : Int, restSeconds : Int }


tabata : Format
tabata =
    Intervals { rounds = 8, workSeconds = 20, restSeconds = 10 }


athleteEndsRounds : Format -> Bool
athleteEndsRounds format =
    case format of
        ForTime _ ->
            True

        Amrap _ ->
            True

        RoundsWithRest _ ->
            True

        Emom _ ->
            False

        Intervals _ ->
            False


{-| `Clock.Timeline` lays out every round, so an endless number would hang the phone.
-}
highestRoundCount : Int
highestRoundCount =
    100


fixedRoundCount : Format -> Maybe Int
fixedRoundCount format =
    case format of
        ForTime { rounds } ->
            Just rounds

        Amrap _ ->
            Nothing

        RoundsWithRest { rounds } ->
            Just rounds

        Emom { rounds } ->
            Just rounds

        Intervals { rounds } ->
            Just rounds


{-| For a prescription with that many different rounds, which the clock should all reach.
-}
withAtLeast : Int -> Format -> Format
withAtLeast count format =
    case format of
        ForTime settings ->
            ForTime { settings | rounds = max count settings.rounds }

        Amrap _ ->
            format

        RoundsWithRest settings ->
            RoundsWithRest { settings | rounds = max count settings.rounds }

        Emom settings ->
            Emom { settings | rounds = max count settings.rounds }

        Intervals settings ->
            Intervals { settings | rounds = max count settings.rounds }


totalSeconds : Format -> Int
totalSeconds format =
    case format of
        ForTime { capSeconds } ->
            capSeconds

        Amrap { seconds } ->
            seconds

        RoundsWithRest { capSeconds } ->
            capSeconds

        Emom { rounds, everySeconds } ->
            rounds * everySeconds

        Intervals { rounds, workSeconds, restSeconds } ->
            rounds * (workSeconds + restSeconds) - restSeconds


{-| In whole minutes, for the seconds of one format or of several together.
-}
timeNeeded : Int -> String
timeNeeded seconds =
    String.fromInt (ceiling (toFloat seconds / 60)) ++ " min"


describe : Format -> String
describe format =
    case format of
        ForTime { capSeconds } ->
            describeRounds format ++ ", " ++ clockTime capSeconds ++ " cap"

        Amrap { seconds } ->
            describeRounds format ++ " " ++ clockTime seconds

        RoundsWithRest { capSeconds } ->
            describeRounds format ++ ", " ++ clockTime capSeconds ++ " cap"

        Emom { rounds, everySeconds } ->
            if everySeconds == 60 then
                describeRounds format ++ " " ++ clockTime (rounds * 60)

            else
                describeRounds format

        Intervals _ ->
            describeRounds format


{-| For beside the time needed, which it leaves out.
-}
describeRounds : Format -> String
describeRounds format =
    case format of
        ForTime { rounds } ->
            if rounds == 1 then
                "For time"

            else
                String.fromInt rounds ++ " rounds for time"

        Amrap _ ->
            "AMRAP"

        RoundsWithRest { rounds, restSeconds } ->
            String.fromInt rounds ++ " rounds, " ++ clockTime restSeconds ++ " rest"

        Emom { rounds, everySeconds } ->
            if everySeconds == 60 then
                "EMOM"

            else
                "Every " ++ clockTime everySeconds ++ " × " ++ String.fromInt rounds

        Intervals { rounds, workSeconds, restSeconds } ->
            String.fromInt rounds ++ " × " ++ clockTime workSeconds ++ " work, " ++ clockTime restSeconds ++ " rest"


explain : Format -> String
explain format =
    case format of
        ForTime { capSeconds } ->
            "Finish all the work as fast as you can. The clock stops at the cap of " ++ clockTime capSeconds ++ "."

        Amrap _ ->
            "Do as many rounds as you can before the time is up."

        RoundsWithRest { capSeconds } ->
            "Do each round at your own pace. Say when it is done, and the clock counts your rest. It stops at the cap of " ++ clockTime capSeconds ++ "."

        Emom { everySeconds } ->
            if everySeconds == 60 then
                "Start the work at the top of every minute. What is left of the minute is your rest."

            else
                "Start a new round every " ++ clockTime everySeconds ++ ". What is left of the round is your rest."

        Intervals _ ->
            "Work until the clock says rest, then be ready to go again."


name : Format -> String
name format =
    case format of
        ForTime _ ->
            "For time"

        Amrap _ ->
            "AMRAP"

        RoundsWithRest _ ->
            "Rounds with rest"

        Emom _ ->
            "EMOM"

        Intervals _ ->
            "Intervals"


clockTime : Int -> String
clockTime seconds =
    String.fromInt (seconds // 60) ++ ":" ++ String.padLeft 2 '0' (String.fromInt (modBy 60 seconds))
