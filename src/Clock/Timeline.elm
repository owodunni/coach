module Clock.Timeline exposing (Cue(..), Phase(..), Segment, Timeline, cues, durationMillis, endRound, finish, fromFormat, fromPrescription, getReadyMillis, latestCueBetween, segmentAt, segments)

import NonEmpty
import Timer.Format exposing (Format(..))
import Workouts.Prescription as Prescription exposing (Prescription)


type Timeline
    = ConsecutiveSegments (List Segment)


{-| With the number of a set when it has the segment to itself.
-}
type alias Segment =
    { phase : Phase
    , round : Int
    , set : Maybe Int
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
    work format |> List.map withoutSet |> afterGetReady


fromPrescription : Prescription -> Timeline
fromPrescription prescription =
    work prescription.format |> List.concatMap (setsInTurn prescription) |> afterGetReady


type alias Stretch =
    { phase : Phase, round : Int, set : Maybe Int, seconds : Int }


withoutSet : ( Phase, Int, Int ) -> Stretch
withoutSet ( phase, round, seconds ) =
    { phase = phase, round = round, set = Nothing, seconds = seconds }


setsInTurn : Prescription -> ( Phase, Int, Int ) -> List Stretch
setsInTurn prescription (( phase, round, _ ) as whole) =
    case ( phase, Prescription.timesOfSets round prescription ) of
        ( Work, Just times ) ->
            NonEmpty.toList times
                |> List.indexedMap (\index seconds -> { phase = Work, round = round, set = Just (index + 1), seconds = seconds })

        _ ->
            [ withoutSet whole ]


afterGetReady : List Stretch -> Timeline
afterGetReady stretches =
    (withoutSet ( GetReady, 1, getReadySeconds ) :: stretches)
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


append : Stretch -> List Segment -> List Segment
append { phase, round, set, seconds } before =
    let
        startMillis : Int
        startMillis =
            before |> List.head |> Maybe.map .endMillis |> Maybe.withDefault 0
    in
    { phase = phase, round = round, set = set, startMillis = startMillis, endMillis = startMillis + seconds * 1000 } :: before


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
