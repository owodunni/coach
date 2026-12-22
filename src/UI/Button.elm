module UI.Button exposing (disabled, link, primary, secondary)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


primary : { label : String, onPress : msg } -> Html msg
primary =
    button "bg-accent text-on-accent"


secondary : { label : String, onPress : msg } -> Html msg
secondary =
    button "border border-line bg-card text-ink"


disabled : String -> Html msg
disabled label =
    Html.button
        [ Attr.type_ "button"
        , Attr.class "min-h-12 rounded-lg bg-accent px-4 font-semibold text-on-accent opacity-50"
        , Attr.disabled True
        ]
        [ Html.text label ]


link : { label : String, href : String } -> Html msg
link { label, href } =
    Html.a
        [ Attr.href href
        , Attr.class "flex min-h-12 items-center justify-center rounded-lg bg-accent px-4 font-semibold text-on-accent"
        ]
        [ Html.text label ]


button : String -> { label : String, onPress : msg } -> Html msg
button colours { label, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Attr.class "min-h-12 cursor-pointer rounded-lg px-4 font-semibold"
        , Attr.class colours
        , Events.onClick onPress
        ]
        [ Html.text label ]
