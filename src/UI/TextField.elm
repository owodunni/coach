module UI.TextField exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { id : String, label : String, value : String, onInput : String -> msg } -> Html msg
view { id, label, value, onInput } =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.label [ Attr.for id, Attr.class "font-medium" ] [ Html.text label ]
        , Html.input
            [ Attr.id id
            , Attr.type_ "text"
            , Attr.value value
            , Attr.class "min-h-12 rounded-lg border border-line bg-card px-3"
            , Events.onInput onInput
            ]
            []
        ]
