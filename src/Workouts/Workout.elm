module Workouts.Workout exposing (Company(..), Workout, blocks, companyName, countName, describe, describeWithNeeds, equipment, exercises, totalSeconds, uses)

import Exercises.Equipment as Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Kind(..), MainBlock)
import Workouts.Prescription as Prescription exposing (Prescription)


type alias Workout =
    { id : String
    , name : String
    , company : Company
    , warmUp : Maybe Prescription
    , mainBlocks : NonEmpty MainBlock
    }


type Company
    = Solo
    | WithPartner


companyName : Company -> String
companyName company =
    case company of
        Solo ->
            "Just me"

        WithPartner ->
            "With a partner"


blocks : Workout -> NonEmpty Block
blocks { warmUp, mainBlocks } =
    let
        ( ( first, untilFirstMain ), later ) =
            NonEmpty.map Block.withSkillBlocks mainBlocks

        others : List Block
        others =
            untilFirstMain ++ List.concatMap NonEmpty.toList later
    in
    case warmUp of
        Just prescription ->
            ( { kind = WarmUp, prescription = prescription }, first :: others )

        Nothing ->
            ( first, others )


prescriptions : Workout -> List Prescription
prescriptions workout =
    blocks workout |> NonEmpty.toList |> List.map .prescription


totalSeconds : Workout -> Int
totalSeconds workout =
    prescriptions workout |> List.map (.format >> Format.totalSeconds) |> List.sum


exercises : Workout -> List Exercise
exercises workout =
    prescriptions workout |> List.concatMap Prescription.allSets |> List.map .exercise


equipment : Workout -> List Equipment
equipment workout =
    let
        needed : List Equipment
        needed =
            exercises workout |> List.concatMap .equipment
    in
    Equipment.all |> List.filter (\item -> List.member item needed)


uses : Exercise -> Workout -> Bool
uses { id } workout =
    exercises workout |> List.any (\used -> used.id == id)


describe : Workout -> String
describe workout =
    case blocks workout of
        ( only, [] ) ->
            Format.describe only.prescription.format

        several ->
            (NonEmpty.toList several |> List.map (.kind >> Block.kindName) |> String.join ", ")
                ++ " · "
                ++ Format.clockTime (totalSeconds workout)


describeWithNeeds : Workout -> String
describeWithNeeds workout =
    (describe workout
        :: List.map Equipment.name (equipment workout)
        ++ (case workout.company of
                Solo ->
                    []

                WithPartner ->
                    [ companyName workout.company ]
           )
    )
        |> String.join " · "


countName : Int -> String
countName count =
    case count of
        0 ->
            "No workouts"

        1 ->
            "1 workout"

        _ ->
            String.fromInt count ++ " workouts"
