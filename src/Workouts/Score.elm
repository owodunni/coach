module Workouts.Score exposing (Measure(..), Progress, Score(..), describe, measure)

import Timer.Format as Format exposing (Format(..))
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Prescription as Prescription


type Score
    = Time Int
    | StoppedByCap Progress
    | RoundsAndReps Progress
    | HeaviestLoad Float
    | Completed


type alias Progress =
    { rounds : Int, extraReps : Int }


{-| What a block is scored by.
-}
type Measure
    = ByTime { rounds : Int }
    | ByRounds
    | ByLoad
    | ByCompletion


measure : Block -> Measure
measure { kind, prescription } =
    case kind of
        WarmUp ->
            ByCompletion

        Main Skill ->
            ByCompletion

        Main Strength ->
            if Prescription.allSets prescription |> List.any (\set -> set.load /= Nothing) then
                ByLoad

            else
                measureFormat prescription.format

        Main Metcon ->
            measureFormat prescription.format


measureFormat : Format -> Measure
measureFormat format =
    case format of
        ForTime { rounds } ->
            ByTime { rounds = rounds }

        Amrap _ ->
            ByRounds

        RoundsWithRest _ ->
            ByCompletion

        Emom _ ->
            ByCompletion

        Intervals _ ->
            ByCompletion


describe : Score -> String
describe score =
    case score of
        Time seconds ->
            Format.clockTime seconds

        StoppedByCap progress ->
            "Cap at " ++ describeProgress progress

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
