module Exercises.Equipment exposing (Equipment, Group(..), choose, groupName, groups, toggleGroup)


type alias Equipment =
    { id : String
    , name : String
    , group : Group
    }


type Group
    = FreeWeights
    | BarsAndRings
    | Machines
    | OddObjects


groups : List Group
groups =
    [ FreeWeights, BarsAndRings, Machines, OddObjects ]


groupName : Group -> String
groupName group =
    case group of
        FreeWeights ->
            "Free weights"

        BarsAndRings ->
            "Bars, rings and bodyweight"

        Machines ->
            "Machines and cardio"

        OddObjects ->
            "Sandbags and odd objects"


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
