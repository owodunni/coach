module UI.Link exposing (external, icon)

import Html exposing (Html)
import Html.Attributes as Attr


{-| Opens in the browser instead of the app.
-}
external : { label : String, href : String } -> Html msg
external { label, href } =
    Html.a
        [ Attr.href href
        , Attr.target "_blank"
        , Attr.rel "noreferrer"
        , Attr.class "flex min-h-11 items-center font-semibold text-accent underline"
        ]
        [ Html.text label ]


{-| The label is for screen readers.
-}
icon : { label : String, icon : Html msg, href : String } -> Html msg
icon link =
    Html.a
        [ Attr.href link.href
        , Attr.attribute "aria-label" link.label
        , Attr.class "-mt-1 -mr-2.5 flex size-11 shrink-0 items-center justify-center rounded-lg text-ink-soft"
        ]
        [ link.icon ]
