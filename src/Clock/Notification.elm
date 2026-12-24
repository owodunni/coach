module Clock.Notification exposing (Count(..), Notification(..), Press(..), Reading)

import Clock.Timeline exposing (Cue)
import Time


{-| What the phone needs to go on with the clock by itself. Android slows the app down when it is not on the
screen, so it knows everything that is still to come.
-}
type Notification
    = Ticking { readings : List Reading, cues : List ( Time.Posix, Cue ), endsAt : Time.Posix }
    | Paused { title : String, detail : String }


{-| What the clock says from a moment on.
-}
type alias Reading =
    { from : Time.Posix
    , title : String
    , detail : String
    , count : Count Time.Posix
    }


type Count moment
    = UpFrom moment
    | DownTo moment


type Press
    = Pause
    | Resume
