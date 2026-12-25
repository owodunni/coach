module Clock.Timeline exposing (Cue(..), Phase(..), Segment, Timeline, cues, durationMillis, endRound, finish, fromFormat, getReadyMillis, latestCueBetween, segmentAt, segments)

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


getReadySeconds : Int
getReadySeconds =
    10


getReadyMillis : Int
getReadyMillis =
    getReadySeconds * 1000


fromFormat : Format -> Timeline
fromFormat format =
    (( GetReady, 1, getReadySeconds ) :: work format)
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

        RoundsWithRest { capSeconds } ->
            [ ( Work, 1, capSeconds ) ]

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


endRound : { atMillis : Int, restSeconds : Int } -> Timeline -> Timeline
endRound { atMillis, restSeconds } timeline =
    let
        split : Segment -> List Segment
        split segment =
            if contains atMillis segment then
                let
                    restEnds : Int
                    restEnds =
                        min segment.endMillis (atMillis + restSeconds * 1000)
                in
                [ { segment | endMillis = atMillis }
                , { segment | phase = Rest, startMillis = atMillis, endMillis = restEnds }
                , { segment | round = segment.round + 1, startMillis = restEnds }
                ]
                    |> List.filter (\{ startMillis, endMillis } -> startMillis < endMillis)

            else
                [ segment ]
    in
    ConsecutiveSegments (List.concatMap split (segments timeline))


finish : Int -> Timeline -> Timeline
finish atMillis timeline =
    segments timeline
        |> List.filter (\segment -> segment.startMillis < atMillis)
        |> List.map (\segment -> { segment | endMillis = min atMillis segment.endMillis })
        |> ConsecutiveSegments


contains : Int -> Segment -> Bool
contains time segment =
    segment.startMillis <= time && time < segment.endMillis


durationMillis : Timeline -> Int
durationMillis timeline =
    segments timeline |> List.map .endMillis |> List.maximum |> Maybe.withDefault 0


segments : Timeline -> List Segment
segments (ConsecutiveSegments inOrder) =
    inOrder


segmentAt : Int -> Timeline -> Maybe Segment
segmentAt time timeline =
    segments timeline |> List.filter (\segment -> time < segment.endMillis) |> List.head


latestCueBetween : Int -> Int -> Timeline -> Maybe Cue
latestCueBetween before after timeline =
    cues timeline
        |> List.filter (\( time, _ ) -> before < time && time <= after)
        |> List.reverse
        |> List.head
        |> Maybe.map Tuple.second


cues : Timeline -> List ( Int, Cue )
cues timeline =
    List.concatMap segmentCues (segments timeline) ++ [ ( durationMillis timeline, Finished ) ]


segmentCues : Segment -> List ( Int, Cue )
segmentCues segment =
    let
        countdown : Int -> List ( Int, Cue )
        countdown seconds =
            List.range 1 seconds
                |> List.reverse
                |> List.map (\secondsLeft -> ( segment.endMillis - secondsLeft * 1000, Countdown ))
                |> List.filter (\( time, _ ) -> time > segment.startMillis)
    in
    case segment.phase of
        GetReady ->
            countdown 5

        Work ->
            ( segment.startMillis, Go ) :: countdown 3

        Rest ->
            ( segment.startMillis, RestNow ) :: countdown 3
