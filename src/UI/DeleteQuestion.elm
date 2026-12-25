module UI.DeleteQuestion exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import UI.Button as Button
import UI.Screen as Screen


view : { name : String, usedBy : List String, onConfirm : msg, onCancel : msg } -> List (Html msg)
view { name, usedBy, onConfirm, onCancel } =
    if List.isEmpty usedBy then
        [ Html.p [ Attr.attribute "role" "status" ] [ Html.text ("Delete " ++ name ++ " for good?") ]
        , Html.div [ Attr.class "grid grid-cols-2 gap-2", Attr.attribute "role" "group", Attr.attribute "aria-label" "Delete" ]
            [ Button.secondary { label = "Keep it", onPress = onCancel }
            , Button.secondary { label = "Yes, delete it", onPress = onConfirm }
            ]
        ]

    else
        [ Screen.message [ Html.text ("You cannot delete it while it is used by " ++ String.join ", " usedBy ++ ".") ]
        , Button.secondary { label = "Close", onPress = onCancel }
        ]
