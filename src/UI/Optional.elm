module UI.Optional exposing (unless, view, when)

{-| What is only sometimes on the screen.
-}

import Html exposing (Html)


view : (a -> Html msg) -> Maybe a -> Html msg
view viewValue =
    Maybe.map viewValue >> Maybe.withDefault (Html.text "")


when : Bool -> Html msg -> Html msg
when isShown content =
    if isShown then
        content

    else
        Html.text ""


unless : Bool -> Html msg -> Html msg
unless isHidden =
    when (not isHidden)
