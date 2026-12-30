module Exercises.Filter exposing (Filter, choiceCount, init, matches)

import Exercises.Exercise exposing (Exercise)
import Exercises.Preference as Preference exposing (Preference, Preferences)
import Exercises.Zones as Zones exposing (Zone)
import Id exposing (EquipmentId)


type alias Filter =
    { zone : Maybe Zone
    , equipment : List EquipmentId
    , noEquipment : Bool
    , preference : Maybe Preference
    }


init : Filter
init =
    { zone = Nothing, equipment = [], noEquipment = False, preference = Nothing }


{-| Besides the zone, which has a chip of its own.
-}
choiceCount : Filter -> Int
choiceCount { equipment, noEquipment, preference } =
    List.length equipment + List.length (List.filter identity [ noEquipment, preference /= Nothing ])


matches : Preferences -> Filter -> Exercise -> Bool
matches preferences filter exercise =
    goesFor filter.zone exercise
        && (filter.preference == Nothing || filter.preference == Preference.chosenFor exercise.id preferences)
        && ((List.isEmpty filter.equipment && not filter.noEquipment)
                || (filter.noEquipment && List.isEmpty exercise.equipment)
                || List.any (\{ id } -> List.member id filter.equipment) exercise.equipment
           )


goesFor : Maybe Zone -> Exercise -> Bool
goesFor wanted { zones } =
    case wanted of
        Just zone ->
            zones |> Maybe.map (Zones.toZones >> .main >> List.member zone) |> Maybe.withDefault False

        Nothing ->
            True
