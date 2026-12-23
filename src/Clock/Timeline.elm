module Clock.Timeline exposing (Cue(..), Phase(..), Segment, Timeline, durationMillis, fromFormat, latestCueBetween, segmentAt)

import Timer.Format exposing (Format(..))


type Timeline
    = ConsecutiveSegments (List Segment)


type alias Segment =
    { phase : Phase
    , round : Int
    , startMillis : Int
    , endMillis : Int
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
        |> ConsecutiveSegments


work : Format -> List ( Phase, Int, Int )
work format =
    case format of
        ForTime { capSeconds } ->
            [ ( Work, 1, capSeconds ) ]

        Amrap { seconds } ->
            [ ( Work, 1, seconds ) ]

        Emom { rounds, everySeconds } ->
            List.range 1 rounds |> List.map (\round -> ( Work, round, everySeconds ))

        Intervals { rounds, workSeconds, restSeconds } ->
            List.range 1 rounds
                |> List.concatMap (\round -> [ ( Rest, round - 1, restSeconds ), ( Work, round, workSeconds ) ])
                |> List.drop 1


append : ( Phase, Int, Int ) -> List Segment -> List Segment
append ( phase, round, seconds ) before =
    let
        startMillis : Int
        startMillis =
            before |> List.head |> Maybe.map .endMillis |> Maybe.withDefault 0
    in
    { phase = phase, round = round, startMillis = startMillis, endMillis = startMillis + seconds * 1000 } :: before


durationMillis : Timeline -> Int
durationMillis (ConsecutiveSegments segments) =
    segments |> List.map .endMillis |> List.maximum |> Maybe.withDefault 0


segmentAt : Int -> Timeline -> Maybe Segment
segmentAt time (ConsecutiveSegments segments) =
    segments |> List.filter (\segment -> time < segment.endMillis) |> List.head


latestCueBetween : Int -> Int -> Timeline -> Maybe Cue
latestCueBetween before after (ConsecutiveSegments segments) =
    (List.concatMap segmentCues segments ++ [ ( durationMillis (ConsecutiveSegments segments), Finished ) ])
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
                |> List.map (\secondsLeft -> ( segment.endMillis - secondsLeft * 1000, Countdown ))
                |> List.filter (\( time, _ ) -> time > segment.startMillis)
    in
    case segment.phase of
        GetReady ->
            countdown

        Work ->
            ( segment.startMillis, Go ) :: countdown

        Rest ->
            ( segment.startMillis, RestNow ) :: countdown
