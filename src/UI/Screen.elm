module UI.Screen exposing (card, message, view, viewWithIcons)

import Html exposing (Html)
import Html.Attributes as Attr


view : Html msg -> List (Html msg) -> Html msg
view title content =
    viewBelow (viewTitle title) content


{-| With icons to tap in the top right corner. Their own padding keeps them off the title.
-}
viewWithIcons : List (Html msg) -> Html msg -> List (Html msg) -> Html msg
viewWithIcons icons title content =
    viewBelow (Html.div [ Attr.class "flex items-start justify-between" ] [ viewTitle title, Html.div [ Attr.class "-mt-1 -mr-2.5 flex" ] icons ]) content


viewTitle : Html msg -> Html msg
viewTitle title =
    Html.h1 [ Attr.class "text-3xl font-bold" ] [ title ]


viewBelow : Html msg -> List (Html msg) -> Html msg
viewBelow top content =
    Html.main_ [ Attr.class "mx-auto flex w-full max-w-md flex-col gap-6 px-4 py-8" ] (top :: content)


card : List (Html msg) -> Html msg
card =
    Html.section [ Attr.class "flex flex-col gap-4 rounded-xl border border-line bg-card p-5" ]


message : List (Html msg) -> Html msg
message text =
    Html.p [ Attr.class "text-ink-soft", Attr.attribute "role" "status" ] text
