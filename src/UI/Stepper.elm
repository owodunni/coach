module UI.Stepper exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import UI.Icon as Icon


view : { label : String, shownLabel : Html msg, value : String, less : Maybe msg, more : Maybe msg } -> Html msg
view { label, shownLabel, value, less, more } =
    Html.div
        [ Attr.class "flex min-h-14 items-center justify-between gap-4"
        , Attr.attribute "role" "group"
        , Attr.attribute "aria-label" label
        ]
        [ Html.span [ Attr.class "font-label" ] [ shownLabel ]
        , Html.div [ Attr.class "flex items-center gap-2" ]
            [ step { icon = Icon.less, label = "Less", onPress = less }
            , Html.output [ Attr.class "w-16 text-center text-value tabular-nums" ] [ Html.text value ]
            , step { icon = Icon.more, label = "More", onPress = more }
            ]
        ]


step : { icon : Html msg, label : String, onPress : Maybe msg } -> Html msg
step { icon, label, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" label
        , Attr.disabled (onPress == Nothing)
        , Attr.class "material-control size-11 cursor-pointer rounded-stepper text-icon-large disabled:cursor-default disabled:opacity-disabled"
        , onPress |> Maybe.map Events.onClick |> Maybe.withDefault (Attr.class "")
        ]
        [ icon ]
