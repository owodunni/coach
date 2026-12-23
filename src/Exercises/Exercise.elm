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


{-| A smaller exercise that prepares for this one.
-}
type Skill
    = Skill Exercise


{-| An exercise that does a similar job with other equipment, or none.
-}
type Substitute
    = Substitute Exercise


skills : Exercise -> List Exercise
skills exercise =
    exercise.skills |> List.map (\(Skill skill) -> skill)


substitutes : Exercise -> List Exercise
substitutes exercise =
    exercise.substitutes |> List.map (\(Substitute substitute) -> substitute)
