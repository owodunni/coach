module Clock.Timeline exposing (Cue(..), Phase(..), Segment, Timeline, at, cueBetween, end, fromFormat)

import Timer.Format exposing (Format(..))


{-| What the clock goes through, in order and without gaps. Times are in
milliseconds since the clock started.
-}
type Timeline
    = Timeline (List Segment)


type alias Segment =
    { phase : Phase
    , round : Int
    , startsAt : Int
    , endsAt : Int
    }


type Phase
    = GetReady
    | Work
    | Rest


type Cue
    = Countdown
    | Go
    | RestNow
    | Finished


fromFormat : Format -> Timeline
fromFormat format =
    (( GetReady, 1, 10 ) :: work format)
        |> List.foldl append []
        |> List.reverse
        |> Timeline


work : Format -> List ( Phase, Int, Int )
work format =
    case format of
        ForTime { capSeconds } ->
            [ ( Work, 1, capSeconds ) ]

        Amrap { seconds } ->
            [ ( Work, 1, seconds ) ]

        Emom { rounds } ->
            List.range 1 rounds |> List.map (\round -> ( Work, round, 60 ))

        Intervals { rounds, workSeconds, restSeconds } ->
            List.range 1 rounds
                |> List.concatMap (\round -> [ ( Rest, round - 1, restSeconds ), ( Work, round, workSeconds ) ])
                |> List.drop 1


append : ( Phase, Int, Int ) -> List Segment -> List Segment
append ( phase, round, seconds ) before =
    let
        startsAt : Int
        startsAt =
            before |> List.head |> Maybe.map .endsAt |> Maybe.withDefault 0
    in
    { phase = phase, round = round, startsAt = startsAt, endsAt = startsAt + seconds * 1000 } :: before


end : Timeline -> Int
end (Timeline segments) =
    segments |> List.map .endsAt |> List.maximum |> Maybe.withDefault 0


{-| Nothing when the clock has run out.
-}
at : Int -> Timeline -> Maybe Segment
at time (Timeline segments) =
    segments |> List.filter (\segment -> time < segment.endsAt) |> List.head


{-| The cue to play when the clock moves from one time to a later one. After a
long jump, as when the phone slept, only the latest cue still matters.
-}
cueBetween : Int -> Int -> Timeline -> Maybe Cue
cueBetween before after (Timeline segments) =
    (List.concatMap segmentCues segments ++ [ ( end (Timeline segments), Finished ) ])
        |> List.filter (\( time, _ ) -> before < time && time <= after)
        |> List.reverse
        |> List.head
        |> Maybe.map Tuple.second


segmentCues : Segment -> List ( Int, Cue )
segmentCues segment =
    let
        countdown : List ( Int, Cue )
        countdown =
            [ 5, 4, 3, 2, 1 ]
                |> List.map (\secondsLeft -> ( segment.endsAt - secondsLeft * 1000, Countdown ))
                |> List.filter (\( time, _ ) -> time > segment.startsAt)
    in
    case segment.phase of
        GetReady ->
            countdown

        Work ->
            ( segment.startsAt, Go ) :: countdown

        Rest ->
            ( segment.startsAt, RestNow ) :: countdown
