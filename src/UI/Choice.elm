module UI.Choice exposing (view)

{-| A titled group of buttons that are each on or off.
-}

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { title : String, options : List { label : String, chosen : Bool, onPress : msg } } -> Html msg
view { title, options } =
    Html.fieldset []
        [ Html.legend [ Attr.class "mb-2 font-medium" ] [ Html.text title ]
        , Html.div [ Attr.class "flex flex-wrap gap-2" ] (List.map viewOption options)
        ]


viewOption : { label : String, chosen : Bool, onPress : msg } -> Html msg
viewOption { label, chosen, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-pressed"
            (if chosen then
                "true"

             else
                "false"
            )
        , Attr.class "min-h-11 min-w-11 cursor-pointer rounded-full border px-4"
        , Attr.class
            (if chosen then
                "border-accent bg-accent text-on-accent"

             else
                "border-line bg-card text-ink"
            )
        , Events.onClick onPress
        ]
        [ Html.text label ]
