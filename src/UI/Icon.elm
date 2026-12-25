module UI.Icon exposing (another, back, book, calendar, check, clipboard, close, delete, down, edit, filter, fold, forward, gear, less, more, pause, play, plus, shuffle, star, starred, stopwatch, undo, unfold, up)

import Html exposing (Html)
import Html.Attributes as Attributes
import Svg exposing (Svg)
import Svg.Attributes as Attr


another : Html msg
another =
    view "another" [ line "M19 12a7 7 0 1 1-2-4.9L19 9M19 4.5V9h-4.5" ]


back : Html msg
back =
    view "back" [ line "M15 5l-7 7 7 7" ]


book : Html msg
book =
    view "book" [ line "M12 7v13M12 7c-2-2-5-2.5-9-2.5V17c4 0 7 .8 9 3 2-2.2 5-3 9-3V4.5c-4 0-7 .5-9 2.5" ]


calendar : Html msg
calendar =
    view "calendar"
        [ Svg.rect [ Attr.x "4", Attr.y "5", Attr.width "16", Attr.height "16", Attr.rx "2" ] []
        , line "M4 10h16M8 3v4M16 3v4"
        , Svg.circle [ Attr.cx "12", Attr.cy "15.5", Attr.r "1.5", Attr.fill "currentColor" ] []
        ]


check : Html msg
check =
    view "check" [ line "M7 12.5l3.5 3.5L17 9" ]


clipboard : Html msg
clipboard =
    view "clipboard"
        [ line "M9 5H7a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V7a2 2 0 0 0-2-2h-2"
        , Svg.rect [ Attr.x "9", Attr.y "3", Attr.width "6", Attr.height "4", Attr.rx "1" ] []
        , line "M9 12h6M9 16h6"
        ]


pause : Html msg
pause =
    view "pause" [ line "M9 6v12M15 6v12" ]


play : Html msg
play =
    view "play" [ line "M8 5.5v13l10.5-6.5z" ]


delete : Html msg
delete =
    view "delete" [ line "M4.5 7h15M9 7V4.5h6V7M6.5 7l1 13h9l1-13M10 11v5M14 11v5" ]


edit : Html msg
edit =
    view "edit" [ line "M4.5 19.5l1-4.5L16 4.5l3.5 3.5L9 18.5zM13.5 7l3.5 3.5" ]


plus : Html msg
plus =
    view "plus" [ line "M12 6v12M6 12h12" ]


shuffle : Html msg
shuffle =
    view "shuffle" [ line "M3 7h3c5 0 6 10 11 10h4M3 17h3c1.7 0 3-1.2 4-2.7M13 9.7C14 8.2 15.3 7 17 7h4M18 4l3 3-3 3M18 14l3 3-3 3" ]


star : Html msg
star =
    view "star" [ line starPath ]


starred : Html msg
starred =
    view "starred" [ Svg.path [ Attr.d starPath, Attr.fill "currentColor" ] [] ]


starPath : String
starPath =
    "M12 4l2.5 5.1 5.6.8-4 3.9.9 5.6-5-2.6-5 2.6.9-5.6-4-3.9 5.6-.8z"


stopwatch : Html msg
stopwatch =
    view "stopwatch"
        [ Svg.circle [ Attr.cx "12", Attr.cy "14", Attr.r "7.5" ] []
        , line "M12 14v-4M10 2.5h4M12 2.5v4M18 7l1.5-1.5"
        ]


filter : Html msg
filter =
    view "filter" [ line "M4 7h11M19 7h1M4 12h3M11 12h9M4 17h7M15 17h5M15 5v4M11 10v4M15 15v4" ]


fold : Html msg
fold =
    view "fold" [ line "M7.5 14.5L12 10l4.5 4.5" ]


forward : Html msg
forward =
    view "forward" [ line "M10 7.5l4.5 4.5-4.5 4.5" ]


gear : Html msg
gear =
    view "gear"
        [ Svg.circle [ Attr.cx "12", Attr.cy "12", Attr.r "3" ] []
        , Svg.circle [ Attr.cx "12", Attr.cy "12", Attr.r "7" ] []
        , viewTeeth
        ]


close : Html msg
close =
    character "close" (Attributes.class "icon-close")


less : Html msg
less =
    character "less" (Attributes.class "icon-less")


more : Html msg
more =
    character "more" (Attributes.class "icon-more")


down : Html msg
down =
    character "down" (Attributes.class "icon-down")


undo : Html msg
undo =
    view "undo" [ line "M9 14L4.5 9.5 9 5M4.5 9.5h9.5a5 5 0 0 1 0 10h-3.5" ]


unfold : Html msg
unfold =
    view "unfold" [ line "M7.5 9.5L12 14l4.5-4.5" ]


up : Html msg
up =
    view "up" [ line "M12 18.5v-13M6.5 11L12 5.5l5.5 5.5" ]


{-| The style sheet says which character, so that a platform can have its own.
-}
character : String -> Html.Attribute msg -> Html msg
character name image =
    Html.span [ image, called name, Attributes.attribute "aria-hidden" "true" ] []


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
view : String -> List (Svg msg) -> Html msg
view name =
    Svg.svg
        [ Attr.viewBox "0 0 24 24"
        , Attr.class "size-icon icon-lines"
        , called name
        , Attributes.attribute "aria-hidden" "true"
        ]


{-| Lets the style sheet of a platform put its own image in place of this one.
-}
called : String -> Html.Attribute msg
called =
    Attributes.attribute "data-icon"
