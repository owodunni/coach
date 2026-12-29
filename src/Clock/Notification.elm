module Clock.Notification exposing (Notification(..), Reading, RoundToEnd)

import Clock.Timeline exposing (Cue, Phase)
import Time


{-| Everything still to come, because Android slows the app down when it is not on the screen.
-}
type Notification
    = Ticking { readings : List Reading, cues : List ( Time.Posix, Cue ), endsAt : Time.Posix }
    | Paused Reading


{-| What the clock says from a moment on. While it is paused, the time stands still at that moment.
-}
type alias Reading =
    { from : Time.Posix
    , phase : Phase
    , title : String
    , detail : String
    , zero : Time.Posix
    , countsDown : Bool
    , roundToEnd : Maybe RoundToEnd
    }


{-| The round that the athlete can end, and what its button says.
-}
type alias RoundToEnd =
    { number : Int, label : String }
