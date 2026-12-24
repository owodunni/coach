port module Clock.Sound exposing (name, play, reach)

import Clock.Timeline exposing (Cue(..))


port playCue : String -> Cmd msg


port reachCue : String -> Cmd msg


{-| A cue that nobody could know before, because the athlete ended the round.
-}
play : Cue -> Cmd msg
play =
    name >> playCue


{-| A cue of the timeline. A phone that shows the clock plays these by itself.
-}
reach : Cue -> Cmd msg
reach =
    name >> reachCue


name : Cue -> String
name cue =
    case cue of
        Countdown ->
            "countdown"

        Go ->
            "go"

        RestNow ->
            "rest"

        Finished ->
            "finished"
