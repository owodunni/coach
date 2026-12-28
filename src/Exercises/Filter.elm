module Exercises.Filter exposing (Filter, equipmentCount, init, matches)

import Exercises.Exercise exposing (Exercise)
import Exercises.Zones as Zones exposing (Zone)
import Id exposing (EquipmentId)


type alias Filter =
    { zone : Maybe Zone
    , equipment : List EquipmentId
    , noEquipment : Bool
    }


init : Filter
init =
    { zone = Nothing, equipment = [], noEquipment = False }


equipmentCount : Filter -> Int
equipmentCount { equipment, noEquipment } =
    List.length equipment + List.length (List.filter identity [ noEquipment ])


matches : Filter -> Exercise -> Bool
matches filter exercise =
    goesFor filter.zone exercise
        && (equipmentCount filter
                == 0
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
