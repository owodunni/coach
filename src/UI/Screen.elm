module UI.Screen exposing (card, message, view)

import Html exposing (Html)
import Html.Attributes as Attr


view : String -> List (Html msg) -> Html msg
view title content =
    Html.main_ [ Attr.class "mx-auto flex w-full max-w-md flex-col gap-6 px-4 py-8" ]
        (Html.h1 [ Attr.class "text-3xl font-bold" ] [ Html.text title ] :: content)


card : List (Html msg) -> Html msg
card =
    Html.section [ Attr.class "flex flex-col gap-4 rounded-xl border border-line bg-card p-5" ]


message : String -> Html msg
message text =
    Html.p [ Attr.class "text-ink-soft", Attr.attribute "role" "status" ] [ Html.text text ]
