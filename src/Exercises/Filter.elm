module Exercises.Filter exposing (Among(..), Filter, choiceCount, init, matches)

import Exercises.Exercise exposing (Exercise)
import Exercises.Zones as Zones exposing (Zone)
import Id exposing (EquipmentId)
import Preferences.Preference as Preference exposing (Preference, Preferences)


type alias Filter =
    { among : Among
    , equipment : List EquipmentId
    , noEquipment : Bool
    }


type Among
    = Everything
    | Chosen Preference
    | InZone Zone


init : Filter
init =
    { among = Everything, equipment = [], noEquipment = False }


{-| Besides what you look among, which has chips of its own.
-}
choiceCount : Filter -> Int
choiceCount { equipment, noEquipment } =
    if noEquipment then
        List.length equipment + 1

    else
        List.length equipment


matches : Preferences -> Filter -> Exercise -> Bool
matches preferences filter exercise =
    isAmong preferences filter.among exercise
        && ((List.isEmpty filter.equipment && not filter.noEquipment)
                || (filter.noEquipment && List.isEmpty exercise.equipment)
                || List.any (\{ id } -> List.member id filter.equipment) exercise.equipment
           )


isAmong : Preferences -> Among -> Exercise -> Bool
isAmong preferences among { id, zones } =
    case among of
        Everything ->
            True

        Chosen preference ->
            Preference.chosenFor (Preference.forExercise id) preferences == Just preference

        InZone zone ->
            zones |> Maybe.map (Zones.toZones >> .main >> List.member zone) |> Maybe.withDefault False
