module Workouts.Workout exposing (Company(..), Workout, blocks, describe, equipment, totalSeconds)

import Exercises.Equipment as Equipment exposing (Equipment)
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


equipment : Workout -> List Equipment
equipment workout =
    let
        needed : List Equipment
        needed =
            prescriptions workout |> List.concatMap Prescription.allSets |> List.concatMap (.exercise >> .equipment)
    in
    Equipment.all |> List.filter (\item -> List.member item needed)


describe : Workout -> String
describe workout =
    case blocks workout of
        ( only, [] ) ->
            Format.describe only.prescription.format

        several ->
            (NonEmpty.toList several |> List.map (.kind >> Block.kindName) |> String.join ", ")
                ++ " · "
                ++ Format.clockTime (totalSeconds workout)
