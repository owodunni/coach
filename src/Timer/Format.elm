module Timer.Format exposing (Format(..), clockTime, describe, explain, tabata, totalSeconds)

{-| Every number is at least 1.
-}


type Format
    = ForTime { rounds : Int, capSeconds : Int }
    | Amrap { seconds : Int }
    | Emom { rounds : Int, everySeconds : Int }
    | Intervals { rounds : Int, workSeconds : Int, restSeconds : Int }


tabata : Format
tabata =
    Intervals { rounds = 8, workSeconds = 20, restSeconds = 10 }


totalSeconds : Format -> Int
totalSeconds format =
    case format of
        ForTime { capSeconds } ->
            capSeconds

        Amrap { seconds } ->
            seconds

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
            "Do as many rounds as you can before the clock runs out."

        Emom { everySeconds } ->
            if everySeconds == 60 then
                "Start the work at the top of every minute. What is left of the minute is your rest."

            else
                "Start a new round every " ++ clockTime everySeconds ++ ". What is left of the round is your rest."

        Intervals _ ->
            "Work until the clock says rest, then be ready to go again."


clockTime : Int -> String
clockTime seconds =
    String.fromInt (seconds // 60) ++ ":" ++ String.padLeft 2 '0' (String.fromInt (modBy 60 seconds))
