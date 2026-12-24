module Clock.Notification exposing (Notification(..), Reading)

import Clock.Timeline exposing (Cue)
import Time


{-| Everything still to come, because Android slows the app down when it is not on the screen.
-}
type Notification
    = Ticking { readings : List Reading, cues : List ( Time.Posix, Cue ), endsAt : Time.Posix }
    | Paused { title : String, detail : String }


type alias Reading =
    { from : Time.Posix
    , title : String
    , detail : String
    , zero : Time.Posix
    , countsDown : Bool
    }
