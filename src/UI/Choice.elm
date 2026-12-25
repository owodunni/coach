module UI.Choice exposing (pressed, view, viewTitled, viewUntitled)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { title : Html msg, options : List { label : String, chosen : Bool, onPress : msg } } -> Html msg
view { title, options } =
    viewTitled title (viewOptions [] options)


viewTitled : Html msg -> Html msg -> Html msg
viewTitled title choices =
    Html.fieldset []
        [ Html.legend [ Attr.class "mb-4 font-label" ] [ title ], choices ]


{-| For choices that speak for themselves. The label is for screen readers.
-}
viewUntitled : { label : String, options : List { label : String, chosen : Bool, onPress : msg } } -> Html msg
viewUntitled { label, options } =
    viewOptions [ Attr.attribute "role" "group", Attr.attribute "aria-label" label ] options


viewOptions : List (Html.Attribute msg) -> List { label : String, chosen : Bool, onPress : msg } -> Html msg
viewOptions attributes options =
    Html.div
        (Attr.class
            (if fitsOneLine (List.map .label options) then
                "segments"

             else
                "flex flex-wrap gap-2"
            )
            :: attributes
        )
        (List.map viewOption options)


{-| On the narrowest phone, with every option as wide as the longest.
-}
fitsOneLine : List String -> Bool
fitsOneLine labels =
    List.length labels * (labels |> List.map String.length |> List.maximum |> Maybe.withDefault 0) <= 36


viewOption : { label : String, chosen : Bool, onPress : msg } -> Html msg
viewOption { label, chosen, onPress } =
    Html.button
        [ Attr.type_ "button"
        , pressed chosen
        , Attr.class "min-h-11 min-w-11 cursor-pointer rounded-choice px-4 py-2"
        , Attr.class
            (if chosen then
                "material-chosen"

             else
                "material-control"
            )
        , Events.onClick onPress
        ]
        [ Html.text label ]


{-| Tells a screen reader whether a button is switched on.
-}
pressed : Bool -> Html.Attribute msg
pressed isOn =
    Attr.attribute "aria-pressed"
        (if isOn then
            "true"

         else
            "false"
        )
