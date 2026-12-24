module UI.Button exposing (close, disabled, externalLink, floating, icon, link, primary, quiet, secondary, secondaryIcon)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import UI.Icon as Icon


primary : { label : String, onPress : msg } -> Html msg
primary =
    button (Attr.class "material-primary")


secondary : { label : String, onPress : msg } -> Html msg
secondary =
    button (Attr.class "material-control")


{-| A small one that stands back, beside a title or a text.
-}
quiet : { label : String, onPress : msg } -> Html msg
quiet { label, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Attr.class "min-h-11 min-w-11 shrink-0 cursor-pointer rounded-button px-2 text-button text-accent"
        , Events.onClick onPress
        ]
        [ Html.text label ]


{-| Beside a button or a field. The label is for screen readers.
-}
secondaryIcon : { label : String, icon : Html msg, onPress : msg } -> Html msg
secondaryIcon options =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" options.label
        , Attr.class "flex size-control shrink-0 cursor-pointer items-center justify-center material-control rounded-button"
        , Events.onClick options.onPress
        ]
        [ options.icon ]


{-| Lies over the screen, with a count unless that is zero. The label is for screen readers.
-}
floating : { label : String, icon : Html msg, count : Int, onPress : msg } -> Html msg
floating options =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label"
            (if options.count == 0 then
                options.label

             else
                options.label ++ ", " ++ String.fromInt options.count
            )
        , Attr.class "relative flex size-floating cursor-pointer items-center justify-center material-floating rounded-floating"
        , Events.onClick options.onPress
        ]
        [ options.icon
        , if options.count == 0 then
            Html.text ""

          else
            Html.span [ Attr.class "absolute -top-1 -right-1 flex size-count items-center justify-center material-count rounded-count text-count" ]
                [ Html.text (String.fromInt options.count) ]
        ]


{-| A cross. The label is for screen readers.
-}
close : { label : String, onPress : msg } -> Html msg
close { label, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" label
        , Attr.class "min-h-11 min-w-11 cursor-pointer rounded-button text-icon text-ink-soft"
        , Events.onClick onPress
        ]
        [ Icon.close ]


{-| The label is for screen readers.
-}
icon : { label : String, icon : Html msg, onPress : msg } -> Html msg
icon options =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" options.label
        , Attr.class "flex size-11 cursor-pointer items-center justify-center rounded-button"
        , Events.onClick options.onPress
        ]
        [ options.icon ]


disabled : String -> Html msg
disabled label =
    Html.button
        [ Attr.type_ "button"
        , Attr.class "material-disabled min-h-control rounded-button px-5 text-button"
        , Attr.disabled True
        ]
        [ Html.text label ]


link : { label : String, href : String } -> Html msg
link =
    anchor []


{-| Opens in the browser instead of the app.
-}
externalLink : { label : String, href : String } -> Html msg
externalLink =
    anchor [ Attr.target "_blank", Attr.rel "noreferrer" ]


anchor : List (Html.Attribute msg) -> { label : String, href : String } -> Html msg
anchor attributes { label, href } =
    Html.a
        (Attr.href href
            :: Attr.class "flex material-primary min-h-control items-center justify-center rounded-button px-5 text-button"
            :: attributes
        )
        [ Html.text label ]


button : Html.Attribute msg -> { label : String, onPress : msg } -> Html msg
button material { label, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Attr.class "min-h-control cursor-pointer rounded-button px-5 text-button"
        , material
        , Events.onClick onPress
        ]
        [ Html.text label ]
