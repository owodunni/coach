module UI.TextField exposing (view, viewLines, viewOptional)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


view : { label : String, value : String, onInput : String -> msg } -> Html msg
view { label, value, onInput } =
    viewLabelled label
        (Html.input
            [ Attr.type_ "text"
            , Attr.value value
            , Attr.maxlength 200
            , Attr.class "material-control min-h-control rounded-field px-4"
            , Events.onInput onInput
            ]
            []
        )


viewOptional : { label : String, value : Maybe String, onInput : Maybe String -> msg } -> Html msg
viewOptional { label, value, onInput } =
    view
        { label = label
        , value = Maybe.withDefault "" value
        , onInput =
            \typed ->
                onInput
                    (if typed == "" then
                        Nothing

                     else
                        Just typed
                    )
        }


{-| For a list, with one item on each line.
-}
viewLines : { label : String, value : String, onInput : String -> msg } -> Html msg
viewLines { label, value, onInput } =
    viewLabelled (label ++ ", one on each line")
        (Html.textarea
            [ Attr.value value
            , Attr.rows 4
            , Attr.class "material-control rounded-field px-4 py-3"
            , Events.onInput onInput
            ]
            []
        )


viewLabelled : String -> Html msg -> Html msg
viewLabelled label control =
    Html.label [ Attr.class "flex flex-col gap-2 font-label" ] [ Html.text label, control ]
