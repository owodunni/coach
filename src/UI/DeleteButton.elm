module UI.DeleteButton exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import UI.Button as Button


{-| Asks once more, because nothing brings it back.
-}
view : { name : String, isAsking : Bool, onPress : msg, onConfirm : msg, onCancel : msg } -> Html msg
view { name, isAsking, onPress, onConfirm, onCancel } =
    if isAsking then
        Html.div [ Attr.class "flex flex-col gap-3", Attr.attribute "role" "group", Attr.attribute "aria-label" "Delete" ]
            [ Html.p [ Attr.attribute "role" "status" ] [ Html.text ("Delete " ++ name ++ " for good?") ]
            , Button.primary { label = "Yes, delete it", onPress = onConfirm }
            , Button.secondary { label = "Keep it", onPress = onCancel }
            ]

    else
        Button.secondary { label = "Delete", onPress = onPress }
