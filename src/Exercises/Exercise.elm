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


{-| How many times as much of it to do, and the id of the exercise. Only the id, so that two exercises
can take the place of each other.
-}
type Substitute
    = Substitute Float String


skills : Exercise -> List Exercise
skills exercise =
    exercise.skills |> List.map (\(Skill skill) -> skill)


{-| Those that are among the exercises, with how many times as much of it to do.
-}
substitutes : List Exercise -> Exercise -> List ( Float, Exercise )
substitutes exercises exercise =
    exercise.substitutes
        |> List.filterMap
            (\(Substitute timesAsMuch id) ->
                exercises
                    |> List.filter (\other -> other.id == id)
                    |> List.head
                    |> Maybe.map (Tuple.pair timesAsMuch)
            )


substituteName : ( Float, Exercise ) -> String
substituteName ( timesAsMuch, { name } ) =
    if timesAsMuch == 1 then
        name

    else
        name ++ " (" ++ String.fromFloat timesAsMuch ++ "×)"


{-| Whether it is that exercise, or leads to it through its skills.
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
                anyNeeds id (skills first ++ others)

        [] ->
            False
