module Clock.Timeline exposing (Cue(..), Phase(..), Segment, Timeline, durationMillis, endRound, finish, fromFormat, getReadyMillis, latestCueBetween, segmentAt)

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


{-| The athlete says the round is done: rest if there is any, then the next round.
The timeline ends when it would have.
-}
endRound : { atMillis : Int, restSeconds : Int } -> Timeline -> Timeline
endRound { atMillis, restSeconds } (ConsecutiveSegments segments) =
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
    ConsecutiveSegments (List.concatMap split segments)


finish : Int -> Timeline -> Timeline
finish atMillis (ConsecutiveSegments segments) =
    segments
        |> List.filter (\segment -> segment.startMillis < atMillis)
        |> List.map (\segment -> { segment | endMillis = min atMillis segment.endMillis })
        |> ConsecutiveSegments


contains : Int -> Segment -> Bool
contains time segment =
    segment.startMillis <= time && time < segment.endMillis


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
