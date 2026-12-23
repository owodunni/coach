module Clock.TimelineTest exposing (suite)

import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Timeline)
import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Timer.Format as Format exposing (Format(..))


suite : Test
suite =
    Test.describe "Clock.Timeline"
        [ Test.fuzz Fuzzers.format "lasts as long as the format, after ten seconds to get ready" <|
            \format ->
                Timeline.durationMillis (Timeline.fromFormat format)
                    |> Expect.equal ((10 + Format.totalSeconds format) * 1000)
        , Test.fuzz2 Fuzzers.format (Fuzz.floatRange 0 0.999) "there is always a segment that contains the time, until the end" <|
            \format fraction ->
                let
                    timeline : Timeline
                    timeline =
                        Timeline.fromFormat format

                    time : Int
                    time =
                        floor (fraction * toFloat (Timeline.durationMillis timeline))
                in
                Timeline.segmentAt time timeline
                    |> Maybe.map (\segment -> segment.startMillis <= time && time < segment.endMillis)
                    |> Expect.equal (Just True)
        , Test.fuzz Fuzzers.format "is over at the end, with a cue" <|
            \format ->
                let
                    timeline : Timeline
                    timeline =
                        Timeline.fromFormat format
                in
                ( Timeline.segmentAt (Timeline.durationMillis timeline) timeline
                , Timeline.latestCueBetween 0 (Timeline.durationMillis timeline) timeline
                )
                    |> Expect.equal ( Nothing, Just Finished )
        , Test.test "beeps through the last five seconds, then says what comes next" <|
            \() ->
                cuesBySecond (Intervals { rounds = 2, workSeconds = 20, restSeconds = 10 })
                    |> Expect.equal
                        (List.concat
                            [ countdownTo 10 ++ [ ( 10, Go ) ]
                            , countdownTo 30 ++ [ ( 30, RestNow ) ]
                            , countdownTo 40 ++ [ ( 40, Go ) ]
                            , countdownTo 60 ++ [ ( 60, Finished ) ]
                            ]
                        )
        , Test.test "an EMOM starts its rounds at a fixed time, without a rest" <|
            \() ->
                [ 10, 129, 130, 249 ]
                    |> List.filterMap (\second -> Timeline.segmentAt (second * 1000) (Timeline.fromFormat (Emom { rounds = 2, everySeconds = 120 })))
                    |> List.map (\segment -> ( segment.phase, segment.round ))
                    |> Expect.equal [ ( Work, 1 ), ( Work, 1 ), ( Work, 2 ), ( Work, 2 ) ]
        ]


countdownTo : Int -> List ( Int, Cue )
countdownTo second =
    List.range (second - 5) (second - 1) |> List.map (\time -> ( time, Countdown ))


cuesBySecond : Format -> List ( Int, Cue )
cuesBySecond format =
    let
        timeline : Timeline
        timeline =
            Timeline.fromFormat format
    in
    List.range 1 (Timeline.durationMillis timeline // 1000)
        |> List.filterMap
            (\second ->
                Timeline.latestCueBetween ((second - 1) * 1000) (second * 1000) timeline
                    |> Maybe.map (Tuple.pair second)
            )
