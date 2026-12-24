module Exercises.Exercise exposing (Exercise, Skill(..), Substitute(..), skills, substitutes)

import Exercises.Equipment exposing (Equipment)


type alias Exercise =
    { id : String
    , name : String
    , equipment : List Equipment
    , summary : String
    , steps : List String
    , skills : List Skill
    , scalings : List String
    , substitutes : List Substitute
    }


type Skill
    = Skill Exercise


type Substitute
    = Substitute Exercise


skills : Exercise -> List Exercise
skills exercise =
    exercise.skills |> List.map (\(Skill skill) -> skill)


substitutes : Exercise -> List Exercise
substitutes exercise =
    exercise.substitutes |> List.map (\(Substitute substitute) -> substitute)
