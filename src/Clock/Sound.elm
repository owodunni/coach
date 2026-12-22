port module Clock.Sound exposing (play)

import Clock.Timeline exposing (Cue(..))


port playCue : String -> Cmd msg


play : Cue -> Cmd msg
play cue =
    playCue <|
        case cue of
            Countdown ->
                "countdown"

            Go ->
                "go"

            RestNow ->
                "rest"

            Finished ->
                "finished"
