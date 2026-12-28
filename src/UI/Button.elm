module UI.Button exposing (Opener, close, disabled, externalLink, icon, opener, openerInRow, openerWithText, primary, quiet, secondary, secondaryIcon)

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


secondaryIcon : { label : String, icon : Html msg, onPress : msg } -> Html msg
secondaryIcon options =
    iconButton [ Attr.class "size-control material-control" ] options.label options.onPress [ options.icon ]


close : { label : String, onPress : msg } -> Html msg
close { label, onPress } =
    iconButton [ Attr.class "size-11 text-icon text-ink-soft" ] label onPress [ Icon.close ]


icon : { label : String, icon : Html msg, onPress : msg } -> Html msg
icon options =
    iconButton [ Attr.class "size-11" ] options.label options.onPress [ options.icon ]


{-| Opens a sheet or a page beside the screen, and looks pressed while that is open. Pressing it again
should close it. The count is on the corner of the icon, unless it is zero.
-}
opener : Opener msg -> Html msg
opener options =
    iconOpener [ Attr.class "size-11", openLook { closed = Attr.class "", isOpen = options.isOpen } ] options


{-| An `opener` beside a field, and as high as that is.
-}
openerInRow : Opener msg -> Html msg
openerInRow options =
    iconOpener [ Attr.class "size-control", openLook { closed = Attr.class "material-control", isOpen = options.isOpen } ] options


{-| An `opener` beside a wide button. The text says what is chosen, if anything is.
-}
openerWithText : { label : String, icon : Html msg, chosen : Maybe String, isOpen : Bool, onPress : msg } -> Html msg
openerWithText options =
    let
        label : String
        label =
            options.label :: List.filterMap identity [ options.chosen ] |> String.join ", "
    in
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" label
        , Attr.class "flex min-h-control shrink-0 cursor-pointer items-center justify-center gap-2 rounded-button px-4 text-button"
        , openLook { closed = Attr.class "material-control", isOpen = options.isOpen }
        , expanded options.isOpen
        , Events.onClick options.onPress
        ]
        [ options.icon, Html.text (Maybe.withDefault options.label options.chosen) ]


type alias Opener msg =
    { label : String, icon : Html msg, count : Int, isOpen : Bool, onPress : msg }


openLook : { closed : Html.Attribute msg, isOpen : Bool } -> Html.Attribute msg
openLook { closed, isOpen } =
    if isOpen then
        Attr.class "bg-accent-soft text-accent"

    else
        closed


expanded : Bool -> Html.Attribute msg
expanded isOpen =
    Attr.attribute "aria-expanded"
        (if isOpen then
            "true"

         else
            "false"
        )


iconOpener : List (Html.Attribute msg) -> Opener msg -> Html msg
iconOpener attributes options =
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
    iconButton
        (Attr.class "relative" :: expanded options.isOpen :: attributes)
        label
        options.onPress
        [ options.icon, count ]


iconButton : List (Html.Attribute msg) -> String -> msg -> List (Html msg) -> Html msg
iconButton attributes label onPress =
    Html.button
        (Attr.type_ "button"
            :: Attr.attribute "aria-label" label
            :: Attr.class "flex shrink-0 cursor-pointer items-center justify-center rounded-button"
            :: Events.onClick onPress
            :: attributes
        )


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
