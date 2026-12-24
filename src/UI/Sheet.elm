module UI.Sheet exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Json.Decode as Decode exposing (Decoder)


{-| Comes up from the bottom, over the screen and the tabs. Swiping it down or tapping beside it
closes it. The corner is for one small thing beside the title.

The sheet lies in something that scrolls, below an empty part as high as the screen. So a swipe moves
it like any other scrolling, and lets go of it either open or out of sight. It closes just before that,
because the scrolling can stop a little short. Being reversed, it starts at its end, where the sheet
is.

-}
view : { title : String, corner : Html msg, onClose : msg } -> List (Html msg) -> Html msg
view { title, corner, onClose } content =
    Html.div
        [ Attr.class "fixed inset-0 z-20 flex snap-y snap-mandatory flex-col-reverse overflow-y-auto overscroll-contain bg-backdrop"
        , Events.on "scroll" (whenNearlyOutOfSight onClose)
        ]
        [ Html.section
            [ Attr.attribute "role" "dialog"
            , Attr.attribute "aria-modal" "true"
            , Attr.attribute "aria-label" title
            , Attr.class "mx-auto flex w-full max-w-page shrink-0 snap-end flex-col gap-4 material-sheet rounded-t-sheet px-4 pt-2"
            ]
            (Html.div [ Attr.class "flex flex-col" ]
                [ Html.div [ Attr.class "mx-auto h-1 w-9 rounded-button bg-line" ] []
                , Html.div [ Attr.class "-mr-2 flex min-h-11 items-center justify-between" ]
                    [ Html.h2 [ Attr.class "text-card-title" ] [ Html.text title ], corner ]
                ]
                :: content
            )
        , Html.button
            [ Attr.type_ "button"
            , Attr.attribute "aria-label" "Close"
            , Attr.class "h-full w-full shrink-0 cursor-pointer snap-start"
            , Events.onClick onClose
            ]
            []
        ]


whenNearlyOutOfSight : msg -> Decoder msg
whenNearlyOutOfSight onClose =
    Decode.map3 (\scrolled height visible -> abs scrolled >= 0.9 * (height - visible))
        (Decode.at [ "target", "scrollTop" ] Decode.float)
        (Decode.at [ "target", "scrollHeight" ] Decode.float)
        (Decode.at [ "target", "clientHeight" ] Decode.float)
        |> Decode.andThen
            (\isNearlyOutOfSight ->
                if isNearlyOutOfSight then
                    Decode.succeed onClose

                else
                    Decode.fail "The sheet can still be seen."
            )
