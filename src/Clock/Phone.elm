port module Clock.Phone exposing (pauses, resumes, show)

{-| `Phone.tla` models the order of what goes both ways: change it with this.
-}

import Clock.Notification exposing (Notification(..), Reading)
import Clock.Sound as Sound
import Clock.Timeline exposing (Phase(..))
import Time


type alias ShownClock =
    { readings : List ShownReading
    , cues : List { at : Int, cue : String }
    , endsAt : Maybe Int
    }


type alias ShownReading =
    { from : Int, phase : String, title : String, detail : String, zero : Int, countsDown : Bool }


port showOnPhone : Maybe ShownClock -> Cmd msg


port pausesOnPhone : (Int -> msg) -> Sub msg


port resumesOnPhone : (Int -> msg) -> Sub msg


show : Maybe Notification -> Cmd msg
show =
    Maybe.map toShownClock >> showOnPhone


pauses : (Time.Posix -> msg) -> Sub msg
pauses toMsg =
    pausesOnPhone (Time.millisToPosix >> toMsg)


resumes : (Time.Posix -> msg) -> Sub msg
resumes toMsg =
    resumesOnPhone (Time.millisToPosix >> toMsg)


toShownClock : Notification -> ShownClock
toShownClock notification =
    case notification of
        Ticking { readings, cues, endsAt } ->
            { readings = List.map toShownReading readings
            , cues = cues |> List.map (\( at, cue ) -> { at = Time.posixToMillis at, cue = Sound.name cue })
            , endsAt = Just (Time.posixToMillis endsAt)
            }

        Paused reading ->
            { readings = [ toShownReading reading ], cues = [], endsAt = Nothing }


toShownReading : Reading -> ShownReading
toShownReading { from, phase, title, detail, zero, countsDown } =
    { from = Time.posixToMillis from
    , phase =
        case phase of
            GetReady ->
                "getReady"

            Work ->
                "work"

            Rest ->
                "rest"
    , title = title
    , detail = detail
    , zero = Time.posixToMillis zero
    , countsDown = countsDown
    }
