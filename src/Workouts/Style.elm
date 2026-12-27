module Workouts.Style exposing (Style(..), all, name)

{-| The tradition a workout comes from, to choose by.
-}


type Style
    = CrossFit
    | Hyrox
    | Tabata
    | Hiit
    | Flow


all : List Style
all =
    [ CrossFit, Hyrox, Tabata, Hiit, Flow ]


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
