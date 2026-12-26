module Timer.Format exposing (Format(..), Rests, athleteEndsRounds, clockTime, describe, describeRounds, explain, fixedRoundCount, haveOneLength, highestRoundCount, name, noRest, restAfter, restsVary, tabata, timeNeeded, totalSeconds, withAtLeast)

import NonEmpty exposing (NonEmpty)


{-| Every number is at least 1, but for a rest, which can be 0.
-}
type Format
    = ForTime { rounds : Int, rests : Rests, capSeconds : Int }
    | Amrap { seconds : Int }
    | OwnPace { rounds : Int, rests : Rests, capSeconds : Int }
    | Emom { rounds : Int, everySeconds : Int }
    | Intervals { rounds : Int, workSeconds : Int, restSeconds : Int }


{-| The seconds of rest after each round, starting over when there are more rounds. There is none after the last round.
-}
type alias Rests =
    NonEmpty Int


noRest : Rests
noRest =
    ( 0, [] )


haveOneLength : Rests -> Bool
haveOneLength ( first, others ) =
    List.all ((==) first) others


restsVary : Format -> Bool
restsVary format =
    case format of
        ForTime { rests } ->
            not (haveOneLength rests)

        OwnPace { rests } ->
            not (haveOneLength rests)

        Amrap _ ->
            False

        Emom _ ->
            False

        Intervals _ ->
            False


{-| Nothing in an EMOM, where it depends on the athlete.
-}
restAfter : Int -> Format -> Int
restAfter round format =
    let
        unlessLast : Int -> Rests -> Int
        unlessLast rounds rests =
            if round < rounds then
                NonEmpty.getCycling (round - 1) rests

            else
                0
    in
    case format of
        ForTime { rounds, rests } ->
            unlessLast rounds rests

        OwnPace { rounds, rests } ->
            unlessLast rounds rests

        Intervals { rounds, restSeconds } ->
            unlessLast rounds ( restSeconds, [] )

        Amrap _ ->
            0

        Emom _ ->
            0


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

        OwnPace _ ->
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

        OwnPace { rounds } ->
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

        OwnPace settings ->
            OwnPace { settings | rounds = max count settings.rounds }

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

        OwnPace { capSeconds } ->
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

        OwnPace { capSeconds } ->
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
        ForTime { rounds, rests } ->
            if rounds == 1 then
                "For time"

            else
                countRounds rounds ++ " for time" ++ describeRests rests

        Amrap _ ->
            "AMRAP"

        OwnPace { rounds, rests } ->
            countRounds rounds
                ++ (if rounds == 1 then
                        ""

                    else
                        describeRests rests
                   )

        Emom { rounds, everySeconds } ->
            if everySeconds == 60 then
                "EMOM"

            else
                "Every " ++ clockTime everySeconds ++ " × " ++ String.fromInt rounds

        Intervals { rounds, workSeconds, restSeconds } ->
            String.fromInt rounds ++ " × " ++ clockTime workSeconds ++ " work, " ++ clockTime restSeconds ++ " rest"


countRounds : Int -> String
countRounds rounds =
    if rounds == 1 then
        "1 round"

    else
        String.fromInt rounds ++ " rounds"


describeRests : Rests -> String
describeRests (( first, _ ) as rests) =
    if not (haveOneLength rests) then
        ", with rest"

    else if first == 0 then
        ""

    else
        ", " ++ clockTime first ++ " rest"


hasRest : { settings | rounds : Int, rests : Rests } -> Bool
hasRest { rounds, rests } =
    rounds > 1 && rests /= noRest


explain : Format -> String
explain format =
    case format of
        ForTime settings ->
            "Finish all the work as fast as you can. "
                ++ (if hasRest settings then
                        "Say when a round is done. The clock counts your rest, and it is part of your time. "

                    else
                        ""
                   )
                ++ "The clock stops at the cap of "
                ++ clockTime settings.capSeconds
                ++ "."

        Amrap _ ->
            "Do as many rounds as you can before the time is up."

        OwnPace settings ->
            "Do each round at your own pace. "
                ++ (if hasRest settings then
                        "Say when it is done, and the clock counts your rest. It"

                    else
                        "The clock"
                   )
                ++ " stops at the cap of "
                ++ clockTime settings.capSeconds
                ++ "."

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

        OwnPace _ ->
            "At your own pace"

        Emom _ ->
            "EMOM"

        Intervals _ ->
            "Intervals"


clockTime : Int -> String
clockTime seconds =
    String.fromInt (seconds // 60) ++ ":" ++ String.padLeft 2 '0' (String.fromInt (modBy 60 seconds))
