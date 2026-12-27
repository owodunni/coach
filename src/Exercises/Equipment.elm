module Exercises.Equipment exposing (Equipment, Group, byGroup, choose, toggleGroup)

import Distinct


type alias Equipment =
    { id : String
    , name : String
    , group : Group
    }


type alias Group =
    { id : String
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


choose : List Equipment -> Bool -> { filter | equipment : List String } -> { filter | equipment : List String }
choose items isChosen filter =
    let
        ids : List String
        ids =
            List.map .id items

        others : List String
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


toggleGroup : Group -> List Group -> List Group
toggleGroup group unfolded =
    if List.member group unfolded then
        List.filter ((/=) group) unfolded

    else
        group :: unfolded
