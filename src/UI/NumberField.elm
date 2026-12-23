module UI.NumberField exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { label : String, startsAs : String, onInput : String -> msg } -> Html msg
view { label, startsAs, onInput } =
    Html.label [ Attr.class "flex w-full items-center justify-between gap-4 font-label" ]
        [ Html.text label
        , Html.input
            [ Attr.type_ "number"
            , Attr.min "0"
            , Attr.step "any"
            , Attr.attribute "inputmode" "decimal"
            , Attr.attribute "value" startsAs
            , Attr.class "material-control min-h-control w-28 rounded-field px-4 text-right text-lead"
            , Events.onInput onInput
            ]
            []
        ]
