module Timer.Format exposing (CappedRounds, Format(..), Rests, athleteEndsRounds, clockTime, describe, describeRounds, explain, fixedRoundCount, highestRoundCount, name, noRest, restAfter, restsVary, tabata, timeNeeded, totalSeconds, withAtLeast)

import Distinct
import NonEmpty exposing (NonEmpty)


{-| Every number is at least 1, but for a rest, which can be 0.
-}
type Format
    = ForTime CappedRounds
    | Amrap { seconds : Int }
    | OwnPace CappedRounds
    | Emom { rounds : Int, everySeconds : Int }
    | Intervals { rounds : Int, workSeconds : Int, restSeconds : Int }


type alias CappedRounds =
    { rounds : Int, rests : Rests, capSeconds : Int }


{-| The seconds of rest after each round, starting over when there are more rounds. There is none after the last round.
-}
type alias Rests =
    NonEmpty Int


noRest : Rests
noRest =
    ( 0, [] )


{-| After every round but the last. Nothing in an EMOM, where it depends on the athlete.
-}
restsBetweenRounds : Format -> List Int
restsBetweenRounds format =
    let
        between : CappedRounds -> List Int
        between { rounds, rests } =
            List.range 0 (rounds - 2) |> List.map (\index -> NonEmpty.getCycling index rests)
    in
    case format of
        ForTime settings ->
            between settings

        Amrap _ ->
            []

        OwnPace settings ->
            between settings

        Emom _ ->
            []

        Intervals { rounds, restSeconds } ->
            List.repeat (rounds - 1) restSeconds


restAfter : Int -> Format -> Int
restAfter round =
    restsBetweenRounds >> List.drop (round - 1) >> List.head >> Maybe.withDefault 0


restsVary : Format -> Bool
restsVary format =
    List.length (Distinct.by identity (restsBetweenRounds format)) > 1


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
        ForTime { rounds } ->
            if rounds == 1 then
                "For time"

            else
                countRounds rounds ++ " for time" ++ describeRests format

        Amrap _ ->
            "AMRAP"

        OwnPace { rounds } ->
            countRounds rounds ++ describeRests format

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


describeRests : Format -> String
describeRests format =
    case Distinct.by identity (restsBetweenRounds format) of
        [] ->
            ""

        [ 0 ] ->
            ""

        [ same ] ->
            ", " ++ clockTime same ++ " rest"

        _ ->
            ", with rest"


hasRest : Format -> Bool
hasRest =
    restsBetweenRounds >> List.any ((/=) 0)


explain : Format -> String
explain format =
    case format of
        ForTime { capSeconds } ->
            "Finish all the work as fast as you can. "
                ++ (if hasRest format then
                        "Say when a round is done. The clock counts your rest, and it is part of your time. "

                    else
                        ""
                   )
                ++ "The clock stops at the cap of "
                ++ clockTime capSeconds
                ++ "."

        Amrap _ ->
            "Do as many rounds as you can before the time is up."

        OwnPace { capSeconds } ->
            "Do each round at your own pace. "
                ++ (if hasRest format then
                        "Say when it is done, and the clock counts your rest. It"

                    else
                        "The clock"
                   )
                ++ " stops at the cap of "
                ++ clockTime capSeconds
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
