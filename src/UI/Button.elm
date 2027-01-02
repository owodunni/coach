module UI.Button exposing (close, disabled, externalLink, foldCard, icon, largeIcon, opener, openerInRow, openerWithText, primary, quiet, secondary, secondaryIcon, star, starLabel, switch, unavailable)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import UI.Choice as Choice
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


{-| As high as a button beside it, to see from across the room.
-}
largeIcon : { label : String, icon : Html msg, onPress : msg } -> Html msg
largeIcon options =
    iconButton [ Attr.class "size-control control-icon" ] options.label options.onPress [ options.icon ]


{-| An icon that is on or off. While off, it has the colour of what it is in.
-}
switch : { label : String, off : Html msg, on : Html msg, isOn : Bool, onPress : msg } -> Html msg
switch { label, off, on, isOn, onPress } =
    let
        ( look, image ) =
            if isOn then
                ( Attr.class "text-accent", on )

            else
                ( Attr.class "", off )
    in
    iconButton [ Attr.class "size-11", look, Choice.pressed isOn ] label onPress [ image ]


star : { name : String, isStarred : Bool, onStar : msg } -> Html msg
star { name, isStarred, onStar } =
    switch { label = starLabel name, off = Icon.star, on = Icon.starred, isOn = isStarred, onPress = onStar }


starLabel : String -> String
starLabel name =
    "Favourite: " ++ name


{-| An icon that cannot do its work now. A press must still say why, so it is not `disabled` to the browser.
-}
unavailable : { label : String, icon : Html msg, onPress : msg } -> Html msg
unavailable options =
    iconButton [ Attr.class "size-11 opacity-disabled", Attr.attribute "aria-disabled" "true" ] options.label options.onPress [ options.icon ]


{-| Shows or hides the rest of a card. While it is folded, a tap anywhere on the card unfolds it.
-}
foldCard : { label : String, isUnfolded : Bool, onToggle : msg } -> Html msg
foldCard { label, isUnfolded, onToggle } =
    if isUnfolded then
        iconButton [ Attr.class "size-11 text-ink-soft", Attr.attribute "aria-expanded" "true" ] label onToggle [ Icon.fold ]

    else
        iconButton [ Attr.class "size-11 covers-card text-ink-soft", Attr.attribute "aria-expanded" "false" ] label onToggle [ Icon.unfold ]


{-| Opens a sheet or a page beside the screen, and looks pressed while that is open.
-}
opener : { label : String, icon : Html msg, isOpen : Bool, onOpen : msg, onClose : msg } -> Html msg
opener options =
    toggle { shape = Attr.class "size-11", closed = Attr.class "", label = options.label } options [ options.icon ]


{-| An `opener` beside a field. The count is on the corner of the icon, unless it is zero.
-}
openerInRow : { label : String, icon : Html msg, count : Int, isOpen : Bool, onOpen : msg, onClose : msg } -> Html msg
openerInRow options =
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
    toggle { shape = Attr.class "relative size-control", closed = Attr.class "material-control", label = label } options [ options.icon, count ]


{-| An `opener` beside a wide button. The text says what is chosen, if anything is.
-}
openerWithText : { label : String, icon : Html msg, chosen : Maybe String, isOpen : Bool, onOpen : msg, onClose : msg } -> Html msg
openerWithText options =
    toggle
        { shape = Attr.class "min-h-control gap-2 px-4 text-button"
        , closed = Attr.class "material-control"
        , label = options.label :: List.filterMap identity [ options.chosen ] |> String.join ", "
        }
        options
        [ options.icon, Html.text (Maybe.withDefault options.label options.chosen) ]


toggle : { shape : Html.Attribute msg, closed : Html.Attribute msg, label : String } -> { options | isOpen : Bool, onOpen : msg, onClose : msg } -> List (Html msg) -> Html msg
toggle { shape, closed, label } { isOpen, onOpen, onClose } =
    if isOpen then
        iconButton [ shape, Attr.class "bg-accent-soft text-accent", Attr.attribute "aria-expanded" "true" ] label onClose

    else
        iconButton [ shape, closed, Attr.attribute "aria-expanded" "false" ] label onOpen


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
