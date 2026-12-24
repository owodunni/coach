module UI.Screen exposing (card, message, view, viewTitle)

import Html exposing (Html)
import Html.Attributes as Attr


view : Html msg -> List (Html msg) -> Html msg
view title content =
    Html.main_ [ Attr.class "mx-auto flex w-full max-w-page flex-col gap-4 px-4 pt-1 pb-6" ] (viewTitle title :: content)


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
