module UI.SearchField exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { label : String, value : String, onInput : String -> msg } -> Html msg
view { label, value, onInput } =
    Html.input
        [ Attr.type_ "search"
        , Attr.placeholder label
        , Attr.attribute "aria-label" label
        , Attr.value value
        , Attr.class "material-control rounded-field min-h-control w-full search-field placeholder:text-ink-soft"
        , Events.onInput onInput
        ]
        []
