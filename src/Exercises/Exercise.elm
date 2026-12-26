module Exercises.Exercise exposing (Exercise, Skill(..), Substitute(..), needs, skills, substituteName, substitutes)

import ById
import Exercises.Equipment exposing (Equipment)
import Exercises.Source exposing (Source)
import Exercises.Video exposing (Video)
import Exercises.Zones exposing (Zones)


{-| One from before there were zones does not say which it has.
-}
type alias Exercise =
    { id : String
    , name : String
    , equipment : List Equipment
    , summary : String
    , steps : List String
    , skills : List Skill
    , scalings : List String
    , substitutes : List Substitute
    , video : Maybe Video
    , sources : List Source
    , zones : Maybe Zones
    }


type Skill
    = Skill Exercise


{-| By its id, so that two exercises can be substitutes for each other.
-}
type Substitute
    = Substitute Float String


skills : Exercise -> List Exercise
skills exercise =
    exercise.skills |> List.map (\(Skill skill) -> skill)


substitutes : List Exercise -> Exercise -> List ( Float, Exercise )
substitutes exercises exercise =
    exercise.substitutes
        |> List.filterMap
            (\(Substitute timesAsMuch id) -> ById.find id exercises |> Maybe.map (Tuple.pair timesAsMuch))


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
