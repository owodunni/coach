module Clock.Timeline exposing (Cue(..), Phase(..), Segment, Timeline, cues, durationMillis, endRound, finish, forgetAfter, fromFormat, fromPrescription, latestCueBetween, segmentAt, segments, workMillisIn, workStartsAt, workStartsInRound)

import List.Extra as List
import NonEmpty
import Timer.Format as Format exposing (Format(..))
import Workouts.Prescription exposing (Prescription)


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


workStartsAt : Timeline -> Int
workStartsAt =
    segments >> List.find (.phase >> (/=) GetReady) >> Maybe.map .startMillis >> Maybe.withDefault 0


fromFormat : Format -> Timeline
fromFormat format =
    (if Format.isFollowAlong format then
        work format

     else
        ( GetReady, 1, getReadySeconds ) :: work format
    )
        |> List.foldl append []
        |> List.reverse
        |> ConsecutiveSegments


fromPrescription : Prescription -> Timeline
fromPrescription { format, rounds } =
    segments (fromFormat format)
        |> List.map
            (\segment ->
                if segment.phase == Work && not (Format.isFollowAlong format) && List.isEmpty (NonEmpty.getCycling (segment.round - 1) rounds) then
                    { segment | phase = Rest }

                else
                    segment
            )
        |> ConsecutiveSegments


work : Format -> List ( Phase, Int, Int )
work format =
    case format of
        ForTime { capSeconds } ->
            [ ( Work, 1, capSeconds ) ]

        Amrap { seconds } ->
            [ ( Work, 1, seconds ) ]

        AmrapWithRest { times, workSeconds, restSeconds } ->
            List.repeat times [ ( Rest, 1, restSeconds ), ( Work, 1, workSeconds ) ]
                |> List.concat
                |> List.drop 1

        OwnPace _ { capSeconds } ->
            [ ( Work, 1, capSeconds ) ]

        Emom { rounds, everySeconds } ->
            List.range 1 rounds |> List.map (\round -> ( Work, round, everySeconds ))

        Intervals { rounds, workSeconds, restSeconds } ->
            List.range 1 rounds
                |> List.concatMap (\round -> [ ( Rest, round - 1, restSeconds ), ( Work, round, workSeconds ) ])
                |> List.drop 1

        FollowAlong { seconds } ->
            [ ( Work, 1, seconds ) ]


append : ( Phase, Int, Int ) -> List Segment -> List Segment
append ( phase, round, seconds ) before =
    let
        startMillis : Int
        startMillis =
            before |> List.head |> Maybe.map .endMillis |> Maybe.withDefault 0
    in
    { phase = phase, round = round, startMillis = startMillis, endMillis = startMillis + seconds * 1000 } :: before


{-| A round that ends during a rest, in an AMRAP that goes on after it, leaves that rest as it is.
-}
endRound : { atMillis : Int, restSeconds : Int } -> Timeline -> Timeline
endRound { atMillis, restSeconds } timeline =
    let
        split : Segment -> List Segment
        split segment =
            if segment.startMillis > atMillis then
                [ { segment | round = segment.round + 1 } ]

            else if contains atMillis segment && segment.phase /= Rest then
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


{-| What is going on goes on until the end, whatever was to come after it.
-}
forgetAfter : { atMillis : Int, endMillis : Int } -> Timeline -> Timeline
forgetAfter { atMillis, endMillis } timeline =
    let
        goOn : Segment -> Segment
        goOn segment =
            if contains atMillis segment then
                { segment | endMillis = endMillis }

            else
                segment
    in
    segments timeline
        |> List.filter (\{ startMillis } -> startMillis <= atMillis)
        |> List.map goOn
        |> ConsecutiveSegments


workStartsInRound : Int -> Timeline -> Maybe Int
workStartsInRound round =
    segments >> List.find (\segment -> segment.phase == Work && segment.round == round) >> Maybe.map .startMillis


{-| Without the rests in between.
-}
workMillisIn : { round : Int, untilMillis : Int } -> Timeline -> Int
workMillisIn { round, untilMillis } timeline =
    segments timeline
        |> List.filter (\segment -> segment.phase == Work && segment.round == round && segment.startMillis < untilMillis)
        |> List.map (\segment -> min untilMillis segment.endMillis - segment.startMillis)
        |> List.sum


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
    segments timeline |> List.find (\segment -> time < segment.endMillis)


latestCueBetween : Int -> Int -> Timeline -> Maybe Cue
latestCueBetween before after timeline =
    cues timeline
        |> List.filter (\( time, _ ) -> before < time && time <= after)
        |> List.last
        |> Maybe.map Tuple.second


cues : Timeline -> List ( Int, Cue )
cues timeline =
    List.concatMap segmentCues (segments timeline) ++ [ ( durationMillis timeline, Finished ) ]


segmentCues : Segment -> List ( Int, Cue )
segmentCues segment =
    let
        countdown : Int -> List ( Int, Cue )
        countdown seconds =
            List.range -seconds -1
                |> List.map (\second -> ( segment.endMillis + second * 1000, Countdown ))
                |> List.filter (\( time, _ ) -> time > segment.startMillis)
    in
    case segment.phase of
        GetReady ->
            countdown 5

        Work ->
            ( segment.startMillis, Go ) :: countdown 3

        Rest ->
            ( segment.startMillis, RestNow ) :: countdown 3
