module UI.Screen exposing (card, message, roomForFloating, view, viewTitle, viewWithActions)

import Html exposing (Html)
import Html.Attributes as Attr


view : Html msg -> List (Html msg) -> Html msg
view title content =
    Html.main_ [ Attr.class "mx-auto flex w-full max-w-page flex-col gap-4 px-4 pt-1 pb-6" ] (viewTitle title :: content)


{-| What you do next stays at the bottom of the screen, and what comes before scrolls behind it.
-}
viewWithActions : List (Html msg) -> Html msg -> List (Html msg) -> Html msg
viewWithActions actions title content =
    Html.main_ [ Attr.class "mx-auto flex min-h-full w-full max-w-page flex-col gap-4 px-4 pt-1" ]
        (viewTitle title
            :: content
            ++ [ Html.div [ Attr.class "sticky bottom-0 -mx-4 mt-auto flex flex-col gap-2 bg-surface px-4 py-3" ] actions ]
        )


{-| Goes last in what scrolls, so that a floating button never hides the end of it.
-}
roomForFloating : Html msg
roomForFloating =
    Html.div [ Attr.class "min-h-floating" ] []


{-| Leaves room on both sides for the icons that Main puts there.
-}
viewTitle : Html msg -> Html msg
viewTitle title =
    Html.h1 [ Attr.class "flex min-h-11 items-center justify-center px-9 text-center text-title" ] [ Html.span [] [ title ] ]


card : List (Html msg) -> Html msg
card =
    Html.section [ Attr.class "flex flex-col gap-3 material-card rounded-card p-4" ]


message : List (Html msg) -> Html msg
message text =
    Html.p [ Attr.class "text-ink-soft", Attr.attribute "role" "status" ] text
