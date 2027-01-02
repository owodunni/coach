module UI.Icon exposing (another, avoid, avoided, back, book, calendar, check, clipboard, close, delete, down, dumbbell, filter, fold, forward, gear, larger, less, lifting, logo, more, pause, planking, play, pressing, profile, pullingUp, running, shuffle, smaller, squatting, star, starred, stop, stopwatch, undo, unfold)

import Html exposing (Html)
import Html.Attributes as Attributes
import Svg exposing (Svg)
import Svg.Attributes as Attr


another : Html msg
another =
    view "another" [ line "M19 12a7 7 0 1 1-2-4.9L19 9M19 4.5V9h-4.5" ]


avoid : Html msg
avoid =
    view "avoid" [ Svg.circle [ Attr.cx "12", Attr.cy "12", Attr.r "9.5" ] [], line "M5.3 5.3l13.4 13.4" ]


avoided : Html msg
avoided =
    view "avoided" [ Svg.path [ Attr.d "M12 1.5a10.5 10.5 0 1 1 0 21a10.5 10.5 0 1 1 0-21M8.7 7.3a1 1 0 0 0-1.4 1.4l8 8a1 1 0 0 0 1.4-1.4z", Attr.fill "currentColor", Attr.fillRule "evenodd", Attr.stroke "none" ] [] ]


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


{-| Play and pause are drawn like those of the Android notification, `ic_pause.xml` and `ic_resume.xml`.
-}
pause : Html msg
pause =
    view "pause" [ solid "M6 5h4v14H6zM14 5h4v14h-4z" ]


play : Html msg
play =
    view "play" [ solid "M7 5v14l11-7z" ]


stop : Html msg
stop =
    view "stop" [ solid "M5 5h14v14H5z" ]


delete : Html msg
delete =
    view "delete" [ line "M3.5 6h17M9 6V3h6v3M5.5 6l1.1 15h10.8l1.1-15M10 10.5v6M14 10.5v6" ]


{-| As large as the gear.
-}
profile : Html msg
profile =
    view "profile"
        [ Svg.circle [ Attr.cx "12", Attr.cy "7", Attr.r "4.5" ] []
        , line "M3 21.5c0-4.5 4-6.7 9-6.7s9 2.2 9 6.7z"
        ]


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
    "M12 2.7l2.9 6 6.6.9-4.7 4.6 1.1 6.6-5.9-3.1-5.9 3.1 1.1-6.6-4.7-4.6 6.6-.9z"


{-| The icon of the app, as in `public/icon.svg`, without its ground. That file is not in a downloaded build.
-}
logo : Html msg
logo =
    Svg.svg
        [ Attr.viewBox "4 4 16 16", Attr.class "size-icon icon-lines", Attributes.attribute "aria-hidden" "true" ]
        [ Svg.circle [ Attr.cx "12", Attr.cy "13", Attr.r "5.5" ] []
        , line "M12 7.5v-2M10.2 5.3h3.6M16.6 8.4l.9-.9M12 13l2.2-2.4"
        ]


stopwatch : Html msg
stopwatch =
    view "stopwatch"
        [ Svg.circle [ Attr.cx "12", Attr.cy "14", Attr.r "7.5" ] []
        , line "M12 14v-4M10 2.5h4M12 2.5v4M18 7l1.5-1.5"
        ]


dumbbell : Html msg
dumbbell =
    view "dumbbell"
        [ Svg.rect [ Attr.x "5", Attr.y "5.5", Attr.width "4", Attr.height "13", Attr.rx "1" ] []
        , Svg.rect [ Attr.x "15", Attr.y "5.5", Attr.width "4", Attr.height "13", Attr.rx "1" ] []
        , line "M2 12h3M9 12h6M19 12h3"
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


larger : Html msg
larger =
    view "larger" [ line "M13.5 10.5l6-6M14 4.5h5.5V10M10.5 13.5l-6 6M10 19.5H4.5V14" ]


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


squatting : Html msg
squatting =
    person ( 12.5, 4 ) "M11 8.5L7 13.5h7l-1.5 7H15M11 8.5l7.5 1.5"


lifting : Html msg
lifting =
    person ( 19, 6.5 ) "M15.5 9L6 8l3 6-1 6.5h2.5M15.5 9v6a2.75 2.75 0 1 0 0 5.5 2.75 2.75 0 0 0 0-5.5"


running : Html msg
running =
    person ( 15, 4 ) "M12.5 8l-2 5.5 4.5 1.5-1 5.5M10.5 13.5L8.5 18H4M6.5 11.5L8 8.5l4.5-.5 2.5 3h3.5"


pressing : Html msg
pressing =
    person ( 12, 7 ) "M2 3h20M2 1.5v3M22 1.5v3M7 3v5l5 3.5L17 8V3M12 11.5V16l-3 5M12 16l3 5"


pullingUp : Html msg
pullingUp =
    person ( 12, 4 ) "M3 7h4M17 7h4M7 7v4l5-1.5 5 1.5V7M12 9.5v5.5l-2 3 1 3.5M12 15l2 3-1 3.5"


planking : Html msg
planking =
    person ( 19.5, 8.5 ) "M16 11L4 16.5l-.5 2M16 11v7.5h4"


person : ( Float, Float ) -> String -> Html msg
person ( headX, headY ) body =
    drawing []
        [ Svg.circle [ Attr.cx (String.fromFloat headX), Attr.cy (String.fromFloat headY), Attr.r "1.5", Attr.fill "currentColor" ] []
        , line body
        ]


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


smaller : Html msg
smaller =
    view "smaller" [ line "M19.5 4.5l-6 6M13.5 5v5.5H19M4.5 19.5l6-6M10.5 19v-5.5H5" ]


solid : String -> Svg msg
solid path =
    Svg.path [ Attr.d path, Attr.fill "currentColor", Attr.stroke "none" ] []


{-| Screen readers skip it, so whatever holds an icon needs a name of its own.
-}
view : String -> List (Svg msg) -> Html msg
view name =
    drawing [ called name ]


drawing : List (Svg.Attribute msg) -> List (Svg msg) -> Html msg
drawing attributes =
    Svg.svg
        (Attr.viewBox "0 0 24 24"
            :: Attr.class "size-icon icon-lines"
            :: Attributes.attribute "aria-hidden" "true"
            :: attributes
        )


{-| Lets the style sheet of a platform put its own image in place of this one.
-}
called : String -> Html.Attribute msg
called =
    Attributes.attribute "data-icon"
