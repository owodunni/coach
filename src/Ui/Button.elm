module Ui.Button exposing (submit)

import Html exposing (Html)
import Html.Attributes as Attr


submit : { label : String, enabled : Bool } -> Html msg
submit { label, enabled } =
    Html.button
        [ Attr.type_ "submit"
        , Attr.disabled (not enabled)
        , Attr.class "min-h-12 cursor-pointer rounded-lg bg-accent px-4 font-semibold text-on-accent disabled:cursor-default disabled:opacity-50"
        ]
        [ Html.text label ]
