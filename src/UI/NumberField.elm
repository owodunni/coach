module UI.NumberField exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { label : String, startsAs : String, onInput : String -> msg } -> Html msg
view { label, startsAs, onInput } =
    Html.label [ Attr.class "flex w-full items-center justify-between gap-4 font-medium" ]
        [ Html.text label
        , Html.input
            [ Attr.type_ "number"
            , Attr.min "0"
            , Attr.step "any"
            , Attr.attribute "inputmode" "decimal"
            , Attr.attribute "value" startsAs
            , Attr.class "min-h-12 w-28 rounded-lg border border-line bg-card px-4 text-right text-lg text-ink"
            , Events.onInput onInput
            ]
            []
        ]
