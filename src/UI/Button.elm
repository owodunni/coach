module UI.Button exposing (close, disabled, externalLink, icon, iconWithCount, link, primary, quiet, secondary, secondaryIcon, secondaryLink)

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


{-| Beside a button or a field.
-}
secondaryIcon : { label : String, icon : Html msg, onPress : msg } -> Html msg
secondaryIcon options =
    iconButton (Attr.class "size-control material-control") options.label options.onPress [ options.icon ]


close : { label : String, onPress : msg } -> Html msg
close { label, onPress } =
    iconButton (Attr.class "size-11 text-icon text-ink-soft") label onPress [ Icon.close ]


icon : { label : String, icon : Html msg, onPress : msg } -> Html msg
icon options =
    iconButton (Attr.class "size-11") options.label options.onPress [ options.icon ]


{-| The count is on the corner of the icon, unless it is zero.
-}
iconWithCount : { label : String, icon : Html msg, count : Int, onPress : msg } -> Html msg
iconWithCount options =
    if options.count == 0 then
        icon { label = options.label, icon = options.icon, onPress = options.onPress }

    else
        iconButton (Attr.class "relative size-11")
            (options.label ++ ", " ++ String.fromInt options.count)
            options.onPress
            [ options.icon
            , Html.span [ Attr.class "absolute top-0.5 right-0.5 flex size-count items-center justify-center material-count rounded-count text-count" ]
                [ Html.text (String.fromInt options.count) ]
            ]


{-| The label is for screen readers.
-}
iconButton : Html.Attribute msg -> String -> msg -> List (Html msg) -> Html msg
iconButton look label onPress =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" label
        , Attr.class "flex shrink-0 cursor-pointer items-center justify-center rounded-button"
        , look
        , Events.onClick onPress
        ]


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
    anchor (Attr.class "material-primary") []


secondaryLink : { label : String, href : String } -> Html msg
secondaryLink =
    anchor (Attr.class "material-control") []


{-| Opens in the browser instead of the app.
-}
externalLink : { label : String, href : String } -> Html msg
externalLink =
    anchor (Attr.class "material-primary") [ Attr.target "_blank", Attr.rel "noreferrer" ]


anchor : Html.Attribute msg -> List (Html.Attribute msg) -> { label : String, href : String } -> Html msg
anchor material attributes { label, href } =
    Html.a
        (Attr.href href
            :: Attr.class "flex min-h-control items-center justify-center rounded-button px-5 text-center text-button"
            :: material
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
