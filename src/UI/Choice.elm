module UI.Choice exposing (Chip, pressed, view, viewChips, viewTitled)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { title : Html msg, options : List { label : String, chosen : Bool, onPress : msg } } -> Html msg
view { title, options } =
    viewTitled title (viewOptions options)


viewTitled : Html msg -> Html msg -> Html msg
viewTitled title choices =
    Html.fieldset []
        [ Html.legend [ Attr.class "mb-4 font-label" ] [ title ], choices ]


type alias Chip msg =
    { label : String, icon : Maybe (Html msg), chosen : Bool, onPress : msg }


viewChips : { label : String, chips : List (Chip msg) } -> Html msg
viewChips { label, chips } =
    Html.div
        [ Attr.attribute "role" "group"
        , Attr.attribute "aria-label" label
        , Attr.class "-mx-4 -my-2 flex gap-2 scroll-px-4 overflow-x-auto px-4 py-2 whitespace-nowrap starts-at-chosen"
        ]
        (List.map viewChip chips)


viewChip : Chip msg -> Html msg
viewChip ({ label, icon } as chip) =
    viewButton [ Attr.class "flex shrink-0 items-center gap-2" ]
        chip
        [ Maybe.withDefault (Html.text "") icon, Html.text label ]


viewOptions : List { label : String, chosen : Bool, onPress : msg } -> Html msg
viewOptions options =
    Html.div
        [ Attr.class
            (if fitsOneLine (List.map .label options) then
                "segments"

             else
                "flex flex-wrap gap-2"
            )
        ]
        (List.map viewOption options)


{-| On the narrowest phone, with every option as wide as the longest.
-}
fitsOneLine : List String -> Bool
fitsOneLine labels =
    List.length labels * (labels |> List.map String.length |> List.maximum |> Maybe.withDefault 0) <= 36


viewOption : { label : String, chosen : Bool, onPress : msg } -> Html msg
viewOption ({ label } as option) =
    viewButton [] option [ Html.text label ]


viewButton : List (Html.Attribute msg) -> { option | chosen : Bool, onPress : msg } -> List (Html msg) -> Html msg
viewButton attributes { chosen, onPress } =
    Html.button
        (Attr.type_ "button"
            :: pressed chosen
            :: Attr.class "min-h-11 min-w-11 cursor-pointer rounded-choice px-4 py-2"
            :: Attr.class
                (if chosen then
                    "material-chosen"

                 else
                    "material-control"
                )
            :: Events.onClick onPress
            :: attributes
        )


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
