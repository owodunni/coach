module Exercises.Exercise exposing (Exercise, Skill(..), Substitute(..), needs, skills, substituteName, substitutes)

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


{-| How many times as much of it to do, and the exercise.
-}
type Substitute
    = Substitute Float Exercise


skills : Exercise -> List Exercise
skills exercise =
    exercise.skills |> List.map (\(Skill skill) -> skill)


substitutes : Exercise -> List Exercise
substitutes exercise =
    exercise.substitutes |> List.map (\(Substitute _ substitute) -> substitute)


substituteName : Substitute -> String
substituteName (Substitute timesAsMuch { name }) =
    if timesAsMuch == 1 then
        name

    else
        name ++ " (" ++ String.fromFloat timesAsMuch ++ "×)"


{-| Whether it is that exercise, or leads to it through its skills and substitutes.
-}
needs : String -> Exercise -> Bool
needs id exercise =
    anyNeeds id [ exercise ]


anyNeeds : String -> List Exercise -> Bool
anyNeeds id exercises =
    case exercises of
        first :: others ->
            if first.id == id then
                True

            else
                anyNeeds id (skills first ++ substitutes first ++ others)

        [] ->
            False
