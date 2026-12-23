module UI.Icon exposing (book, calendar, clipboard, close, down, dumbbell, gear, less, more, stopwatch)

import Html exposing (Html)
import Html.Attributes
import Svg exposing (Svg)
import Svg.Attributes as Attr


book : Html msg
book =
    view [ line "M12 7v13M12 7c-2-2-5-2.5-9-2.5V17c4 0 7 .8 9 3 2-2.2 5-3 9-3V4.5c-4 0-7 .5-9 2.5" ]


calendar : Html msg
calendar =
    view
        [ Svg.rect [ Attr.x "4", Attr.y "5", Attr.width "16", Attr.height "16", Attr.rx "2" ] []
        , line "M4 10h16M8 3v4M16 3v4"
        , Svg.circle [ Attr.cx "12", Attr.cy "15.5", Attr.r "1.5", Attr.fill "currentColor" ] []
        ]


clipboard : Html msg
clipboard =
    view
        [ line "M9 5H7a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V7a2 2 0 0 0-2-2h-2"
        , Svg.rect [ Attr.x "9", Attr.y "3", Attr.width "6", Attr.height "4", Attr.rx "1" ] []
        , line "M9 12h6M9 16h6"
        ]


stopwatch : Html msg
stopwatch =
    view
        [ Svg.circle [ Attr.cx "12", Attr.cy "14", Attr.r "7.5" ] []
        , line "M12 14v-4M10 2.5h4M12 2.5v4M18 7l1.5-1.5"
        ]


dumbbell : Html msg
dumbbell =
    view [ line "M7 6v12M17 6v12M3.5 9v6M20.5 9v6M7 12h10" ]


gear : Html msg
gear =
    view
        [ Svg.circle [ Attr.cx "12", Attr.cy "12", Attr.r "3" ] []
        , Svg.circle [ Attr.cx "12", Attr.cy "12", Attr.r "7" ] []
        , viewTeeth
        ]


close : Html msg
close =
    character "icon-close"


less : Html msg
less =
    character "icon-less"


more : Html msg
more =
    character "icon-more"


down : Html msg
down =
    character "icon-down"


{-| The style sheet says which character, so that a platform can have its own.
-}
character : String -> Html msg
character class =
    Html.span [ Html.Attributes.class class, Html.Attributes.attribute "aria-hidden" "true" ] []


{-| Eight dashes around a circle.
-}
viewTeeth : Svg msg
viewTeeth =
    Svg.circle
        [ Attr.cx "12"
        , Attr.cy "12"
        , Attr.r "9"
        , Attr.pathLength "16"
        , Attr.strokeDasharray "1 1"
        , Attr.strokeDashoffset "0.5"
        , Attr.strokeLinecap "butt"
        , Attr.strokeWidth "3"
        ]
        []


line : String -> Svg msg
line path =
    Svg.path [ Attr.d path ] []


{-| Screen readers skip it, so whatever holds an icon needs a name of its own.
-}
view : List (Svg msg) -> Html msg
view =
    Svg.svg
        [ Attr.viewBox "0 0 24 24"
        , Attr.class "size-6"
        , Attr.fill "none"
        , Attr.stroke "currentColor"
        , Attr.strokeWidth "2"
        , Attr.strokeLinecap "round"
        , Attr.strokeLinejoin "round"
        , Html.Attributes.attribute "aria-hidden" "true"
        ]
