port module Clock.Phone exposing (hideBars, pauses, resumes, roundsDone, show)

import Clock.Notification exposing (Notification(..), Reading, RoundToEnd)
import Clock.Sound as Sound exposing (Tone)
import Clock.Timeline exposing (Phase(..))
import Time


type alias ShownClock =
    { readings : List ShownReading
    , cues : List { at : Int, tone : Tone }
    , endsAt : Maybe Int
    }


type alias ShownReading =
    { from : Int, phase : String, title : String, detail : String, zero : Int, countsDown : Bool, roundToEnd : Maybe RoundToEnd }


port showOnPhone : Maybe ShownClock -> Cmd msg


{-| Android's status and navigation bars.
-}
port hideBars : Bool -> Cmd msg


port pausesOnPhone : (Int -> msg) -> Sub msg


port resumesOnPhone : (Int -> msg) -> Sub msg


port roundsDoneOnPhone : ({ at : Int, round : Int } -> msg) -> Sub msg


show : Maybe Notification -> Cmd msg
show =
    Maybe.map toShownClock >> showOnPhone


pauses : (Time.Posix -> msg) -> Sub msg
pauses toMsg =
    pausesOnPhone (Time.millisToPosix >> toMsg)


resumes : (Time.Posix -> msg) -> Sub msg
resumes toMsg =
    resumesOnPhone (Time.millisToPosix >> toMsg)


roundsDone : ({ at : Time.Posix, round : Int } -> msg) -> Sub msg
roundsDone toMsg =
    roundsDoneOnPhone (\{ at, round } -> toMsg { at = Time.millisToPosix at, round = round })


toShownClock : Notification -> ShownClock
toShownClock notification =
    case notification of
        Ticking { readings, cues, endsAt } ->
            { readings = List.map toShownReading readings
            , cues = cues |> List.map (\( at, cue ) -> { at = Time.posixToMillis at, tone = Sound.tone cue })
            , endsAt = Just (Time.posixToMillis endsAt)
            }

        Paused reading ->
            { readings = [ toShownReading reading ], cues = [], endsAt = Nothing }


toShownReading : Reading -> ShownReading
toShownReading { from, phase, title, detail, zero, countsDown, roundToEnd } =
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
    , roundToEnd = roundToEnd
    }
