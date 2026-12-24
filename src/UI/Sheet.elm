module UI.Sheet exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


{-| Comes up from the bottom, over the screen and the tabs. Tapping beside it closes it. The corner
is for one small thing beside the title.
-}
view : { title : String, corner : Html msg, onClose : msg } -> List (Html msg) -> Html msg
view { title, corner, onClose } content =
    Html.div [ Attr.class "fixed inset-0 z-20 flex flex-col bg-backdrop" ]
        [ Html.button
            [ Attr.type_ "button"
            , Attr.attribute "aria-label" "Close"
            , Attr.class "min-h-11 w-full flex-1 cursor-pointer"
            , Events.onClick onClose
            ]
            []
        , Html.section
            [ Attr.attribute "role" "dialog"
            , Attr.attribute "aria-modal" "true"
            , Attr.attribute "aria-label" title
            , Attr.class "mx-auto flex min-h-0 w-full max-w-page flex-col gap-4 overflow-y-auto material-sheet rounded-t-sheet px-4 pt-2"
            ]
            (Html.div [ Attr.class "-mr-2 flex min-h-11 items-center justify-between" ]
                [ Html.h2 [ Attr.class "text-card-title" ] [ Html.text title ], corner ]
                :: content
            )
        ]
