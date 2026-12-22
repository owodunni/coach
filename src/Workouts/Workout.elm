module Workouts.Workout exposing (Company(..), Movement, Workout, doses, equipment)

import Exercises.Equipment as Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Timer.Format exposing (Format)


type alias Workout =
    { id : String
    , name : String
    , company : Company
    , format : Format
    , movements : List Movement
    }


type Company
    = Solo
    | WithPartner


type alias Movement =
    { dose : String
    , exercise : Exercise
    }


doses : List Movement -> List ( String, String )
doses =
    List.map (\{ dose, exercise } -> ( dose, exercise.name ))


equipment : Workout -> List Equipment
equipment workout =
    Equipment.all
        |> List.filter (\item -> List.any (.exercise >> .equipment >> List.member item) workout.movements)
