module UI.Select exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Json.Decode as Decode


{-| For more options than `UI.Choice` has room for.
-}
view : { label : String, options : List { label : String, chosen : Bool, onPress : msg } } -> Html msg
view { label, options } =
    Html.label [ Attr.class "flex min-w-0 flex-1 flex-col gap-2 font-label" ]
        [ Html.text label
        , Html.span [ Attr.class "flex material-control rounded-field pr-3" ]
            [ Html.select
                [ Attr.class "min-h-control w-full pl-3"
                , Events.on "change" (Events.targetValue |> Decode.andThen (chosenFrom (List.map .onPress options)))
                ]
                (List.indexedMap
                    (\index option ->
                        Html.option [ Attr.value (String.fromInt index), Attr.selected option.chosen ] [ Html.text option.label ]
                    )
                    options
                )
            ]
        ]


chosenFrom : List msg -> String -> Decode.Decoder msg
chosenFrom messages value =
    String.toInt value
        |> Maybe.andThen (\index -> messages |> List.drop index |> List.head)
        |> Maybe.map Decode.succeed
        |> Maybe.withDefault (Decode.fail "This is not one of the options.")
