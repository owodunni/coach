module Timer.Format exposing (CappedRounds, Format(..), Rests, TimedRounds(..), athleteEndsRounds, clockTime, describe, describeRounds, equipment, exercises, explain, fixedRoundCount, highestRoundCount, isFollowAlong, name, noRest, restAfter, restsBetweenRounds, restsVary, tabata, timeNeeded, totalSeconds)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Video exposing (Video)
import NonEmpty exposing (NonEmpty)


{-| Every number is at least 1, but for a rest, which can be 0. An AMRAP with rest has work at least twice, and
its rests are not between rounds: a round goes on after one. A follow-along lists what a video cannot tell:
its equipment, and its exercises when we know them.
-}
type Format
    = ForTime CappedRounds
    | Amrap { seconds : Int }
    | AmrapWithRest { times : Int, workSeconds : Int, restSeconds : Int }
    | OwnPace TimedRounds CappedRounds
    | Emom { rounds : Int, everySeconds : Int }
    | Intervals { rounds : Int, workSeconds : Int, restSeconds : Int }
    | FollowAlong { video : Video, seconds : Int, equipment : List Equipment, exercises : List Exercise }


{-| Who ends a round that is only a time, such as a hold of ten seconds.
-}
type TimedRounds
    = EndedByAthlete
    | EndedByClock


type alias CappedRounds =
    { rounds : Int, rests : Rests, capSeconds : Int }


{-| The seconds of rest after each round, starting over when there are more rounds. There is none after the last round.
-}
type alias Rests =
    NonEmpty Int


noRest : Rests
noRest =
    ( 0, [] )


{-| All that differs between formats, but for how we describe them.
-}
type alias Facts =
    { name : String
    , rounds : Maybe Int
    , rests : Rests
    , totalSeconds : Int
    , athleteEndsRounds : Bool
    , isFollowAlong : Bool
    , equipment : List Equipment
    , exercises : List Exercise
    }


facts : Format -> Facts
facts format =
    case format of
        ForTime { rounds, rests, capSeconds } ->
            { name = "For time", rounds = Just rounds, rests = rests, totalSeconds = capSeconds, athleteEndsRounds = True, isFollowAlong = False, equipment = [], exercises = [] }

        Amrap { seconds } ->
            { name = "AMRAP", rounds = Nothing, rests = noRest, totalSeconds = seconds, athleteEndsRounds = True, isFollowAlong = False, equipment = [], exercises = [] }

        AmrapWithRest { times, workSeconds, restSeconds } ->
            { name = "AMRAP with rest", rounds = Nothing, rests = noRest, totalSeconds = withRestBetween times workSeconds restSeconds, athleteEndsRounds = True, isFollowAlong = False, equipment = [], exercises = [] }

        OwnPace _ { rounds, rests, capSeconds } ->
            { name = "At your own pace", rounds = Just rounds, rests = rests, totalSeconds = capSeconds, athleteEndsRounds = True, isFollowAlong = False, equipment = [], exercises = [] }

        Emom { rounds, everySeconds } ->
            { name = "EMOM", rounds = Just rounds, rests = noRest, totalSeconds = rounds * everySeconds, athleteEndsRounds = False, isFollowAlong = False, equipment = [], exercises = [] }

        Intervals { rounds, workSeconds, restSeconds } ->
            { name = "Intervals", rounds = Just rounds, rests = ( restSeconds, [] ), totalSeconds = withRestBetween rounds workSeconds restSeconds, athleteEndsRounds = False, isFollowAlong = False, equipment = [], exercises = [] }

        FollowAlong followAlong ->
            { name = "Follow-along", rounds = Just 1, rests = noRest, totalSeconds = followAlong.seconds, athleteEndsRounds = False, isFollowAlong = True, equipment = followAlong.equipment ++ List.concatMap .equipment followAlong.exercises |> Distinct.byId, exercises = followAlong.exercises }


withRestBetween : Int -> Int -> Int -> Int
withRestBetween times workSeconds restSeconds =
    times * (workSeconds + restSeconds) - restSeconds


{-| After every round but the last. In an EMOM it depends on the athlete.
-}
restsBetweenRounds : Format -> List Int
restsBetweenRounds format =
    let
        { rounds, rests } =
            facts format
    in
    List.range 0 (Maybe.withDefault 1 rounds - 2) |> List.map (\index -> NonEmpty.getCycling index rests)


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
athleteEndsRounds =
    facts >> .athleteEndsRounds


isFollowAlong : Format -> Bool
isFollowAlong =
    facts >> .isFollowAlong


{-| Only what no set needs.
-}
equipment : Format -> List Equipment
equipment =
    facts >> .equipment


{-| Only those in a video. Those of any other format are in its rounds.
-}
exercises : Format -> List Exercise
exercises =
    facts >> .exercises


{-| `Clock.Timeline` lays out every round, so an endless number would hang the phone.
-}
highestRoundCount : Int
highestRoundCount =
    100


fixedRoundCount : Format -> Maybe Int
fixedRoundCount =
    facts >> .rounds


totalSeconds : Format -> Int
totalSeconds =
    facts >> .totalSeconds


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

        AmrapWithRest _ ->
            describeRounds format

        OwnPace _ { capSeconds } ->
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

        AmrapWithRest { times, workSeconds, restSeconds } ->
            "AMRAP " ++ String.fromInt times ++ " × " ++ clockTime workSeconds ++ ", " ++ clockTime restSeconds ++ " rest"

        OwnPace _ { rounds } ->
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

        AmrapWithRest { times, workSeconds } ->
            "Do as many rounds as you can in " ++ String.fromInt times ++ " × " ++ clockTime workSeconds ++ ". After each rest, go on where you stopped."

        OwnPace timedRounds { capSeconds } ->
            "Do each round at your own pace. "
                ++ (if hasRest format then
                        (if timedRounds == EndedByClock then
                            "A round that is only a time ends by itself. Say when another one"

                         else
                            "Say when it"
                        )
                            ++ " is done, and the clock counts your rest. It"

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
name =
    facts >> .name


clockTime : Int -> String
clockTime seconds =
    String.fromInt (seconds // 60) ++ ":" ++ String.padLeft 2 '0' (String.fromInt (modBy 60 seconds))
