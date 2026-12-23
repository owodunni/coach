module Workouts.Workout exposing (Company(..), Workout, allParts, describe, equipment, totalSeconds)

import Exercises.Equipment as Equipment exposing (Equipment)
import Timer.Format as Format
import Workouts.Part as Part exposing (Part)


type alias Workout =
    { id : String
    , name : String
    , company : Company
    , parts : ( Part, List Part )
    }


type Company
    = Solo
    | WithPartner


allParts : Workout -> List Part
allParts { parts } =
    Tuple.first parts :: Tuple.second parts


totalSeconds : Workout -> Int
totalSeconds workout =
    allParts workout |> List.map (.format >> Format.totalSeconds) |> List.sum


equipment : Workout -> List Equipment
equipment workout =
    let
        needed : List Equipment
        needed =
            allParts workout |> List.concatMap .movements |> List.concatMap (.exercise >> .equipment)
    in
    Equipment.all |> List.filter (\item -> List.member item needed)


describe : Workout -> String
describe workout =
    case workout.parts of
        ( only, [] ) ->
            Format.describe only.format

        _ ->
            (allParts workout |> List.map (.kind >> Part.kindName) |> String.join ", ")
                ++ " · "
                ++ Format.clockTime (totalSeconds workout)
