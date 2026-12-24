module Timer.Format exposing (Format(..), athleteEndsRounds, clockTime, describe, explain, fixedRoundCount, highestRoundCount, name, tabata, totalSeconds, withAtLeast)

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


describe : Format -> String
describe format =
    case format of
        ForTime { rounds, capSeconds } ->
            (if rounds == 1 then
                "For time"

             else
                String.fromInt rounds ++ " rounds for time"
            )
                ++ ", "
                ++ clockTime capSeconds
                ++ " cap"

        Amrap { seconds } ->
            "AMRAP " ++ clockTime seconds

        RoundsWithRest { rounds, restSeconds, capSeconds } ->
            String.fromInt rounds ++ " rounds, " ++ clockTime restSeconds ++ " rest, " ++ clockTime capSeconds ++ " cap"

        Emom { rounds, everySeconds } ->
            if everySeconds == 60 then
                "EMOM " ++ clockTime (rounds * 60)

            else
                "Every " ++ clockTime everySeconds ++ " × " ++ String.fromInt rounds

        Intervals { rounds, workSeconds, restSeconds } ->
            String.fromInt rounds ++ " × " ++ clockTime workSeconds ++ " work, " ++ clockTime restSeconds ++ " rest"


explain : Format -> String
explain format =
    case format of
        ForTime _ ->
            "Finish all the work as fast as you can. The clock stops at the cap."

        Amrap _ ->
            "Do as many rounds as you can before the time is up."

        RoundsWithRest _ ->
            "Do each round at your own pace. Say when it is done, and the clock counts your rest."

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
