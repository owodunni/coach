module Exercises.Equipment exposing (Equipment, Group, byGroup, choose)

import Distinct
import Id exposing (EquipmentId, GroupId)


type alias Equipment =
    { id : EquipmentId
    , name : String
    , group : Group
    }


type alias Group =
    { id : GroupId
    , name : String
    , position : Int
    }


byGroup : List Equipment -> List ( Group, List Equipment )
byGroup equipment =
    equipment
        |> List.map .group
        |> Distinct.byId
        |> List.sortBy .position
        |> List.map (\group -> ( group, List.filter (\item -> item.group.id == group.id) equipment ))


choose : List Equipment -> Bool -> { filter | equipment : List EquipmentId } -> { filter | equipment : List EquipmentId }
choose items isChosen filter =
    let
        ids : List EquipmentId
        ids =
            List.map .id items

        others : List EquipmentId
        others =
            List.filter (\id -> not (List.member id ids)) filter.equipment
    in
    { filter
        | equipment =
            if isChosen then
                others ++ ids

            else
                others
    }
