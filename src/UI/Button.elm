module UI.Button exposing (close, disabled, externalLink, icon, opener, primary, quiet, quietFor, quietLink, secondary, secondaryIcon, secondaryIconLink)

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
quiet =
    quietWith []


{-| One of several that say the same, so that a screen reader needs to hear what it is for.
-}
quietFor : { label : String, for : String, onPress : msg } -> Html msg
quietFor { label, for, onPress } =
    quietWith [ Attr.attribute "aria-label" (label ++ " " ++ for) ] { label = label, onPress = onPress }


quietWith : List (Html.Attribute msg) -> { label : String, onPress : msg } -> Html msg
quietWith attributes { label, onPress } =
    Html.button
        (Attr.type_ "button"
            :: Attr.class "min-h-11 min-w-11 shrink-0 cursor-pointer rounded-button px-2 text-button text-accent"
            :: Events.onClick onPress
            :: attributes
        )
        [ Html.text label ]


quietLink : { label : String, href : String } -> Html msg
quietLink { label, href } =
    Html.a
        [ Attr.href href
        , Attr.class "flex min-h-11 shrink-0 items-center rounded-button px-2 text-button text-accent"
        ]
        [ Html.text label ]


secondaryIcon : { label : String, icon : Html msg, onPress : msg } -> Html msg
secondaryIcon options =
    iconButton (Attr.class "size-control material-control") options.label options.onPress [ options.icon ]


secondaryIconLink : { label : String, icon : Html msg, href : String } -> Html msg
secondaryIconLink options =
    Html.a
        [ Attr.href options.href
        , Attr.attribute "aria-label" options.label
        , Attr.class "flex size-control shrink-0 items-center justify-center material-control rounded-button"
        ]
        [ options.icon ]


close : { label : String, onPress : msg } -> Html msg
close { label, onPress } =
    iconButton (Attr.class "size-11 text-icon text-ink-soft") label onPress [ Icon.close ]


icon : { label : String, icon : Html msg, onPress : msg } -> Html msg
icon options =
    iconButton (Attr.class "size-11") options.label options.onPress [ options.icon ]


{-| Opens a sheet or a page beside the screen, and looks pressed while that is open. Pressing it again
should close it. The count is on the corner of the icon, unless it is zero.
-}
opener : { label : String, icon : Html msg, count : Int, isOpen : Bool, onPress : msg } -> Html msg
opener options =
    let
        ( label, count ) =
            if options.count == 0 then
                ( options.label, Html.text "" )

            else
                ( options.label ++ ", " ++ String.fromInt options.count
                , Html.span [ Attr.class "absolute top-0.5 right-0.5 flex size-count items-center justify-center material-count rounded-count text-count" ]
                    [ Html.text (String.fromInt options.count) ]
                )
    in
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" label
        , Attr.attribute "aria-expanded"
            (if options.isOpen then
                "true"

             else
                "false"
            )
        , Attr.class "relative flex size-11 shrink-0 cursor-pointer items-center justify-center rounded-button"
        , Attr.class
            (if options.isOpen then
                "bg-accent-soft text-accent"

             else
                ""
            )
        , Events.onClick options.onPress
        ]
        [ options.icon, count ]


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


{-| Opens in the browser instead of the app.
-}
externalLink : { label : String, href : String } -> Html msg
externalLink { label, href } =
    Html.a
        [ Attr.href href
        , Attr.target "_blank"
        , Attr.rel "noreferrer"
        , Attr.class "flex min-h-control items-center justify-center material-primary rounded-button px-5 text-center text-button"
        ]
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
