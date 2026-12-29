module Exercises.EquipmentView exposing (checkListGroups)

import Exercises.Equipment as Equipment exposing (Equipment, Group)
import UI.CheckList as CheckList


checkListGroups :
    { unfolded : List Group
    , isChecked : Equipment -> Bool
    , star : Equipment -> Maybe { isStarred : Bool, onStar : msg }
    , onToggle : Group -> msg
    , onCheck : List Equipment -> Bool -> msg
    }
    -> List Equipment
    -> List (CheckList.Group msg)
checkListGroups { unfolded, isChecked, star, onToggle, onCheck } equipment =
    Equipment.byGroup equipment
        |> List.map
            (\( group, items ) ->
                { title = group.name
                , isUnfolded = List.member group unfolded
                , onToggle = onToggle group
                , onCheckAll = onCheck items
                , rows = List.map (\item -> { name = item.name, isChecked = isChecked item, onCheck = onCheck [ item ], star = star item }) items
                }
            )
