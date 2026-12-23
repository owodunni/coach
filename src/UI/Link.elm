module UI.Link exposing (external)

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
