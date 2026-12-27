module Exercises.Exercise exposing (Exercise, Skill(..), Substitute(..), needs, skills, substituteName, substitutes, substitutesBy, withAllSkills)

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
substitutes exercises =
    substitutesBy (\id -> ById.find id exercises)


substitutesBy : (String -> Maybe Exercise) -> Exercise -> List ( Float, Exercise )
substitutesBy find exercise =
    exercise.substitutes
        |> List.filterMap
            (\(Substitute timesAsMuch id) -> find id |> Maybe.map (Tuple.pair timesAsMuch))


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
    withAllSkills [ exercise ] |> List.any (\needed -> needed.id == id)


{-| With their skills, the skills of those, and so on.
-}
withAllSkills : List Exercise -> List Exercise
withAllSkills =
    addWithSkills []


addWithSkills : List Exercise -> List Exercise -> List Exercise
addWithSkills found exercises =
    case exercises of
        first :: others ->
            addWithSkills (first :: found) (skills first ++ others)

        [] ->
            found
