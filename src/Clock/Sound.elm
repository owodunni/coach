port module Clock.Sound exposing (Tone, play, reach, tone)

import Clock.Timeline exposing (Cue(..))


type alias Tone =
    { hertz : Int, seconds : Float }


port playTone : Tone -> Cmd msg


port reachTone : Tone -> Cmd msg


{-| A cue that nobody could know before, because the athlete ended the round.
-}
play : Cue -> Cmd msg
play =
    tone >> playTone


{-| A cue of the timeline. A phone that shows the clock plays these by itself.
-}
reach : Cue -> Cmd msg
reach =
    tone >> reachTone


tone : Cue -> Tone
tone cue =
    case cue of
        Countdown ->
            { hertz = 660, seconds = 0.15 }

        Go ->
            { hertz = 1320, seconds = 0.7 }

        RestNow ->
            { hertz = 440, seconds = 0.7 }

        Finished ->
            { hertz = 1320, seconds = 1.5 }
