module Workouts.Workout exposing (Company(..), Movement, Workout, equipment)

import Exercises.Equipment as Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Timer.Format exposing (Format)


type alias Workout =
    { name : String
    , company : Company
    , format : Format
    , movements : List Movement
    }


type Company
    = Solo
    | WithPartner


{-| The dose is how much to do, in the words a coach would write on the board.
-}
type alias Movement =
    { dose : String
    , exercise : Exercise
    }


equipment : Workout -> List Equipment
equipment workout =
    Equipment.all
        |> List.filter (\item -> List.any (.exercise >> .equipment >> List.member item) workout.movements)
