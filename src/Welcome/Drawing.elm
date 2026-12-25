module Welcome.Drawing exposing (view)

import Html exposing (Html)
import Html.Attributes as Attributes
import Svg exposing (Svg)
import Svg.Attributes as Attr


{-| A kettlebell inside a clock of eight times work and rest.
-}
view : Html msg
view =
    Svg.svg
        [ Attr.viewBox "0 0 200 200"
        , Attr.class "mx-auto h-52 min-h-24 shrink text-on-hero"
        , Attributes.attribute "aria-hidden" "true"
        ]
        [ Svg.g [ Attr.class "text-hero" ] [ Svg.circle [ Attr.cx "100", Attr.cy "100", Attr.r "100", Attr.fill "currentColor" ] [] ]
        , Svg.g [ Attr.class "text-warm-up" ] [ viewPhases { start = 0, length = 1.7 } ]
        , Svg.g [ Attr.class "text-rest-soft" ] [ viewPhases { start = 2, length = 0.7 } ]
        , Svg.path [ Attr.d "M80 92C62 46 138 46 120 92", Attr.fill "none", Attr.stroke "currentColor", Attr.strokeWidth "11" ] []
        , Svg.path [ Attr.d "M82 140a32 32 0 1 1 36 0z", Attr.fill "currentColor", Attr.stroke "currentColor", Attr.strokeWidth "4", Attr.strokeLinejoin "round" ] []
        ]


viewPhases : { start : Float, length : Float } -> Svg msg
viewPhases { start, length } =
    Svg.circle
        [ Attr.cx "100"
        , Attr.cy "100"
        , Attr.r "80"
        , Attr.fill "none"
        , Attr.stroke "currentColor"
        , Attr.strokeWidth "9"
        , Attr.pathLength "24"
        , Attr.strokeDasharray (String.fromFloat length ++ " " ++ String.fromFloat (3 - length))
        , Attr.strokeDashoffset (String.fromFloat -start)
        , Attr.transform "rotate(-90 100 100)"
        ]
        []
