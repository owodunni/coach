module UI.Sheet exposing (Options, Place(..), view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Json.Decode as Decode exposing (Decoder)
import UI.Button as Button


type Place
    = OverScreen
    | InSidePanel


type alias Options msg =
    { title : String, corner : Html msg, action : Html msg, onClose : msg }


{-| The `corner` is for one small thing beside the title, and the `action` is the button at the
bottom. Both stay in sight when the content is long and scrolls between them.
-}
view : Place -> Options msg -> List (Html msg) -> Html msg
view place =
    case place of
        OverScreen ->
            viewOverScreen

        InSidePanel ->
            viewInSidePanel


{-| Does not cover the screen, which shows at once what you choose here. So it needs no button to be done, only
a cross.
-}
viewInSidePanel : Options msg -> List (Html msg) -> Html msg
viewInSidePanel { title, corner, onClose } content =
    Html.section
        [ Attr.attribute "role" "dialog"
        , Attr.attribute "aria-label" title
        , Attr.class "mx-auto flex min-h-0 w-full max-w-page flex-1 flex-col gap-4 px-4 pt-1 pb-3"
        ]
        [ Html.div [ Attr.class "flex min-h-11 items-center gap-1 panel-title" ]
            [ Html.h2 [ Attr.class "flex-1 text-card-title" ] [ Html.text title ]
            , corner
            , Html.div [ Attr.class "material-floating rounded-floating" ] [ Button.close { label = "Close", onPress = onClose } ]
            ]
        , Html.div [ Attr.class "-mx-4 -my-2 flex min-h-0 flex-1 flex-col gap-6 overflow-y-auto px-4 py-2" ] content
        ]


{-| Comes up from the bottom, over the screen and the tabs. Swiping it down or tapping beside it
closes it.

A swipe is ordinary scrolling: the sheet lies below an empty button as high as the screen, and snaps
either open or out of sight. It comes back unless you pull it down a quarter of the way
(`snap-start-from-a-quarter`), in Safari half of it. `flex-col-reverse` makes the scrolling start at the bottom, where the
sheet is. Long content scrolls by itself. The browser keeps a swipe with what it scrolled first, so one
that scrolls the content back to its top does not close the sheet, and one that starts there does. The
sheet closes at nine tenths of the way, because the scrolling can stop just short of the end.

All that scrolls comes up together (`sheet-entrance`). Were only the sheet to move, Safari would make
room for it below, and scroll there and back while it comes up.

-}
viewOverScreen : Options msg -> List (Html msg) -> Html msg
viewOverScreen { title, corner, action, onClose } content =
    Html.div
        [ Attr.class "fixed inset-0 z-20 overflow-hidden bg-backdrop backdrop-entrance" ]
        [ Html.div
            [ Attr.class "flex h-full snap-y snap-mandatory flex-col-reverse overflow-y-auto overscroll-none sheet-entrance"
            , Events.on "scroll" (whenNearlyOutOfSight onClose)
            ]
            [ Html.section
                [ Attr.attribute "role" "dialog"
                , Attr.attribute "aria-modal" "true"
                , Attr.attribute "aria-label" title
                , Attr.class "mx-auto flex max-h-11/12 w-full max-w-page shrink-0 snap-end flex-col gap-4 material-sheet rounded-t-sheet px-4 pt-2"
                ]
                [ Html.div [ Attr.class "flex flex-col" ]
                    [ Html.div [ Attr.class "mx-auto h-1 w-9 rounded-handle bg-handle" ] []
                    , Html.div [ Attr.class "-mr-2 flex min-h-11 items-center justify-between" ]
                        [ Html.h2 [ Attr.class "text-card-title" ] [ Html.text title ], corner ]
                    ]
                , Html.div [ Attr.class "-mx-4 -my-2 flex min-h-0 flex-col gap-6 overflow-y-auto px-4 py-2" ] content
                , action
                ]
            , Html.button
                [ Attr.type_ "button"
                , Attr.attribute "aria-label" "Close"
                , Attr.class "h-full w-full shrink-0 cursor-pointer snap-start-from-a-quarter"
                , Events.onClick onClose
                ]
                []
            ]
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
