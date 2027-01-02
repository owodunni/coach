module Workouts.Score exposing (Measure(..), Progress, Score(..), describe, measure, measureFormat, rank, secondsUntilStopped)

import Timer.Format as Format exposing (Format(..))
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Prescription as Prescription


type Score
    = Time Int
    | StoppedByCap Progress
    | StoppedEarly { seconds : Int, rounds : Int }
    | RoundsAndReps Progress
    | HeaviestLoad Float
    | Completed


type alias Progress =
    { rounds : Int, extraReps : Int }


type Measure
    = ByTime
    | ByRounds
    | ByFinishing
    | ByLoad { withoutLoad : Measure }
    | ByCompletion


measure : Block -> Measure
measure { kind, prescription } =
    case kind of
        WarmUp ->
            ByCompletion

        SkillBlock ->
            ByCompletion

        Main Strength ->
            if Prescription.allSets prescription |> List.any (\set -> set.load /= Nothing) then
                ByLoad { withoutLoad = measureFormat prescription.format }

            else
                measureFormat prescription.format

        Main Metcon ->
            measureFormat prescription.format

        Main Flow ->
            measureFormat prescription.format

        CoolDown ->
            ByCompletion


measureFormat : Format -> Measure
measureFormat format =
    case format of
        ForTime _ ->
            ByTime

        Amrap _ ->
            ByRounds

        AmrapWithRest _ ->
            ByRounds

        OwnPace _ _ ->
            ByFinishing

        Emom _ ->
            ByCompletion

        Intervals _ ->
            ByCompletion

        FollowAlong _ ->
            ByCompletion


describe : Score -> String
describe score =
    case score of
        Time seconds ->
            Format.clockTime seconds

        StoppedByCap progress ->
            "Cap at " ++ describeProgress progress

        StoppedEarly { seconds, rounds } ->
            "Stopped at "
                ++ Format.clockTime seconds
                ++ (if rounds == 0 then
                        ""

                    else
                        ", after " ++ describeProgress { rounds = rounds, extraReps = 0 }
                   )

        RoundsAndReps progress ->
            describeProgress progress

        HeaviestLoad kilograms ->
            String.fromFloat kilograms ++ " kg"

        Completed ->
            "Completed"


describeProgress : Progress -> String
describeProgress { rounds, extraReps } =
    String.fromInt rounds
        ++ (if rounds == 1 then
                " round"

            else
                " rounds"
           )
        ++ (if extraReps == 0 then
                ""

            else
                " + " ++ String.fromInt extraReps
           )


{-| Higher is better, for scores of the same work. Finishing beats the cap. None when there is nothing to beat.
-}
rank : Score -> Maybe (List Float)
rank score =
    case score of
        Time seconds ->
            Just [ 1, toFloat -seconds ]

        StoppedByCap progress ->
            rankProgress progress

        StoppedEarly _ ->
            Nothing

        RoundsAndReps progress ->
            rankProgress progress

        HeaviestLoad kilograms ->
            Just [ kilograms ]

        Completed ->
            Nothing


rankProgress : Progress -> Maybe (List Float)
rankProgress { rounds, extraReps } =
    if rounds == 0 && extraReps == 0 then
        Nothing

    else
        Just [ 0, toFloat rounds, toFloat extraReps ]


{-| Nothing unless the athlete stopped before the end.
-}
secondsUntilStopped : Score -> Maybe Int
secondsUntilStopped score =
    case score of
        StoppedEarly { seconds } ->
            Just seconds

        Time _ ->
            Nothing

        StoppedByCap _ ->
            Nothing

        RoundsAndReps _ ->
            Nothing

        HeaviestLoad _ ->
            Nothing

        Completed ->
            Nothing
