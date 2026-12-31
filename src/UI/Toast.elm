module UI.Toast exposing (Toast, Toasts, close, none, show, view)

{-| Says for a moment what just changed, and can take it back. A new one replaces the one before.
-}

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Html.Keyed as Keyed
import Json.Decode as Decode
import UI.Button as Button
import UI.Optional as Optional


{-| The number tells a toast from the one before, so that each has its own time.
-}
type Toasts undo
    = Toasts { number : Int, shown : Maybe (Toast undo) }


type alias Toast undo =
    { text : String, detail : String, undo : Maybe undo }


none : Toasts undo
none =
    Toasts { number = 0, shown = Nothing }


show : Toast undo -> Toasts undo -> Toasts undo
show toast (Toasts { number }) =
    Toasts { number = number + 1, shown = Just toast }


close : Toasts undo -> Toasts undo
close (Toasts toasts) =
    Toasts { toasts | shown = Nothing }


{-| Always there, because screen readers only announce changes inside it.
-}
view : { onUndo : undo -> msg, onEnd : msg } -> Toasts undo -> Html msg
view { onUndo, onEnd } (Toasts { number, shown }) =
    Keyed.node "div"
        [ Attr.attribute "aria-live" "polite", Attr.class "toast-place" ]
        (case shown of
            Just { text, detail, undo } ->
                [ ( String.fromInt number
                  , Html.div
                        [ Attr.class "flex items-center gap-2 material-toast rounded-card px-4 py-1 shows-for-a-while"
                        , Events.on "animationend" (Decode.succeed onEnd)
                        ]
                        [ Html.p [ Attr.class "py-2" ]
                            [ Html.text text
                            , Optional.unless (detail == "") (Html.span [ Attr.class "block text-detail" ] [ Html.text detail ])
                            ]
                        , Optional.view (\toUndo -> Html.span [ Attr.class "-mr-2" ] [ Button.quiet { label = "Undo", onPress = onUndo toUndo } ]) undo
                        ]
                  )
                ]

            Nothing ->
                []
        )
