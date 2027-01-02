module Workouts.Style exposing (Style(..), all, comesUnasked, isForFlows, name)


type Style
    = CrossFit
    | Hyrox
    | Tabata
    | Hiit
    | Flow
    | Calisthenics
    | Yoga


all : List Style
all =
    [ CrossFit, Hyrox, Tabata, Hiit, Flow, Calisthenics, Yoga ]


{-| Who opens the app for a hard workout does not expect to get yoga.
-}
comesUnasked : Style -> Bool
comesUnasked =
    (/=) Yoga


{-| A flow has one of these, and no other block has.
-}
isForFlows : Style -> Bool
isForFlows style =
    List.member style [ Flow, Yoga ]


name : Style -> String
name style =
    case style of
        CrossFit ->
            "CrossFit"

        Hyrox ->
            "Hyrox"

        Tabata ->
            "Tabata"

        Hiit ->
            "HIIT"

        Flow ->
            "Flow"

        Calisthenics ->
            "Calisthenics"

        Yoga ->
            "Yoga"
