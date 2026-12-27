module Timer.Format exposing (CappedRounds, Format(..), Rests, athleteEndsRounds, clockTime, describe, describeRounds, equipment, explain, fixedRoundCount, highestRoundCount, isFollowAlong, name, noRest, restAfter, restsVary, tabata, timeNeeded, totalSeconds)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Video exposing (Video)
import NonEmpty exposing (NonEmpty)


{-| Every number is at least 1, but for a rest, which can be 0. Nobody has to know which exercises are in a video, so
a follow-along says itself what you need for it.
-}
type Format
    = ForTime CappedRounds
    | Amrap { seconds : Int }
    | OwnPace CappedRounds
    | Emom { rounds : Int, everySeconds : Int }
    | Intervals { rounds : Int, workSeconds : Int, restSeconds : Int }
    | FollowAlong { video : Video, seconds : Int, equipment : List Equipment }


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

        FollowAlong _ ->
            []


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

        FollowAlong _ ->
            False


isFollowAlong : Format -> Bool
isFollowAlong format =
    case format of
        FollowAlong _ ->
            True

        _ ->
            False


{-| Besides that of the exercises.
-}
equipment : Format -> List Equipment
equipment format =
    case format of
        FollowAlong followAlong ->
            followAlong.equipment

        _ ->
            []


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

        FollowAlong _ ->
            Just 1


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

        FollowAlong { seconds } ->
            seconds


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

        FollowAlong { seconds } ->
            describeRounds format ++ " " ++ clockTime seconds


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

        FollowAlong _ ->
            name format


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

        FollowAlong _ ->
            "Do what you see in the video. It says when to work and when to rest, so there is no clock."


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

        FollowAlong _ ->
            "Follow-along"


clockTime : Int -> String
clockTime seconds =
    String.fromInt (seconds // 60) ++ ":" ++ String.padLeft 2 '0' (String.fromInt (modBy 60 seconds))
