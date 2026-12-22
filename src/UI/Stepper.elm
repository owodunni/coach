module UI.Stepper exposing (view)

{-| A number changed by tapping less or more. Without a message, that side has
reached its limit.
-}

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { label : String, value : String, less : Maybe msg, more : Maybe msg } -> Html msg
view { label, value, less, more } =
    Html.div
        [ Attr.class "flex items-center justify-between gap-4"
        , Attr.attribute "role" "group"
        , Attr.attribute "aria-label" label
        ]
        [ Html.span [ Attr.class "font-medium" ] [ Html.text label ]
        , Html.div [ Attr.class "flex items-center gap-2" ]
            [ step { symbol = "−", label = "Less", onPress = less }
            , Html.output [ Attr.class "w-16 text-center text-xl font-bold tabular-nums" ] [ Html.text value ]
            , step { symbol = "+", label = "More", onPress = more }
            ]
        ]


step : { symbol : String, label : String, onPress : Maybe msg } -> Html msg
step { symbol, label, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" label
        , Attr.disabled (onPress == Nothing)
        , Attr.class "size-12 cursor-pointer rounded-full border border-line bg-card text-2xl disabled:cursor-default disabled:opacity-50"
        , onPress |> Maybe.map Events.onClick |> Maybe.withDefault (Attr.class "")
        ]
        [ Html.text symbol ]
