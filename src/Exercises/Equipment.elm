module Exercises.Equipment exposing (Equipment, Group(..), distinct, groupName, groups)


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


{-| Each once, in the order they are first needed.
-}
distinct : List Equipment -> List Equipment
distinct =
    List.foldl
        (\item found ->
            if List.any (\{ id } -> id == item.id) found then
                found

            else
                item :: found
        )
        []
        >> List.reverse
