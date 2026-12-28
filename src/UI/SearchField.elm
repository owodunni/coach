module UI.SearchField exposing (view, viewWithAction)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


{-| With an icon to tap inside it, at its end.
-}
viewWithAction : { label : String, value : String, onInput : String -> msg, action : Html msg } -> Html msg
viewWithAction { label, value, onInput, action } =
    Html.div [ Attr.class "relative" ]
        [ viewField (Attr.class "pr-12") { label = label, value = value, onInput = onInput }
        , Html.div [ Attr.class "absolute inset-y-0 right-0 flex items-center" ] [ action ]
        ]


view : { label : String, value : String, onInput : String -> msg } -> Html msg
view =
    viewField (Attr.class "")


viewField : Html.Attribute msg -> { label : String, value : String, onInput : String -> msg } -> Html msg
viewField room { label, value, onInput } =
    Html.input
        [ Attr.type_ "search"
        , Attr.placeholder label
        , Attr.attribute "aria-label" label
        , Attr.value value
        , Attr.class "material-control rounded-field min-h-control w-full search-field placeholder:text-ink-soft"
        , room
        , Events.onInput onInput
        ]
        []
