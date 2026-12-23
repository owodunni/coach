module Workouts.Part exposing (Kind(..), Movement, Part, doses, kindName)

import Exercises.Exercise exposing (Exercise)
import Timer.Format exposing (Format)


type alias Part =
    { kind : Kind
    , format : Format
    , movements : List Movement
    }


type Kind
    = WarmUp
    | Skill
    | Strength
    | Metcon


type alias Movement =
    { dose : String
    , exercise : Exercise
    }


kindName : Kind -> String
kindName kind =
    case kind of
        WarmUp ->
            "Warm-up"

        Skill ->
            "Skill"

        Strength ->
            "Strength"

        Metcon ->
            "Metcon"


doses : List Movement -> List ( String, String )
doses =
    List.map (\{ dose, exercise } -> ( dose, exercise.name ))
