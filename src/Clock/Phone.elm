port module Clock.Phone exposing (pauses, resumes, show)

{-| `Phone.tla` models the order of what goes both ways: change it with this.
-}

import Clock.Notification exposing (Notification(..))
import Clock.Sound as Sound
import Time


type alias ShownClock =
    { readings : List { from : Int, title : String, detail : String, zero : Int, countsDown : Bool }
    , cues : List { at : Int, cue : String }
    , endsAt : Maybe Int
    }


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
            { readings =
                readings
                    |> List.map
                        (\{ from, title, detail, zero, countsDown } ->
                            { from = Time.posixToMillis from, title = title, detail = detail, zero = Time.posixToMillis zero, countsDown = countsDown }
                        )
            , cues = cues |> List.map (\( at, cue ) -> { at = Time.posixToMillis at, cue = Sound.name cue })
            , endsAt = Just (Time.posixToMillis endsAt)
            }

        Paused { title, detail } ->
            { readings = [ { from = 0, title = title, detail = detail, zero = 0, countsDown = False } ]
            , cues = []
            , endsAt = Nothing
            }
