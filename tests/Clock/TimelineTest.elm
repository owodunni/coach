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
                Timeline.end (Timeline.fromFormat format)
                    |> Expect.equal ((10 + Format.totalSeconds format) * 1000)
        , Test.fuzz2 Fuzzers.format (Fuzz.floatRange 0 0.999) "there is always a segment that contains the time, until the end" <|
            \format fraction ->
                let
                    timeline : Timeline
                    timeline =
                        Timeline.fromFormat format

                    time : Int
                    time =
                        floor (fraction * toFloat (Timeline.end timeline))
                in
                Timeline.at time timeline
                    |> Maybe.map (\segment -> segment.startsAt <= time && time < segment.endsAt)
                    |> Expect.equal (Just True)
        , Test.fuzz Fuzzers.format "is over at the end, with a cue" <|
            \format ->
                let
                    timeline : Timeline
                    timeline =
                        Timeline.fromFormat format
                in
                ( Timeline.at (Timeline.end timeline) timeline
                , Timeline.cueBetween 0 (Timeline.end timeline) timeline
                )
                    |> Expect.equal ( Nothing, Just Finished )
        , Test.test "beeps through the last five seconds, then says what comes next" <|
            \() ->
                cues (Intervals { rounds = 2, workSeconds = 20, restSeconds = 10 })
                    |> Expect.equal
                        (List.concat
                            [ countdownTo 10 ++ [ ( 10, Go ) ]
                            , countdownTo 30 ++ [ ( 30, RestNow ) ]
                            , countdownTo 40 ++ [ ( 40, Go ) ]
                            , countdownTo 60 ++ [ ( 60, Finished ) ]
                            ]
                        )
        , Test.test "an EMOM goes again every minute without a rest" <|
            \() ->
                [ 10, 70, 129 ]
                    |> List.filterMap (\second -> Timeline.at (second * 1000) (Timeline.fromFormat (Emom { rounds = 2 })))
                    |> List.map (\segment -> ( segment.phase, segment.round ))
                    |> Expect.equal [ ( Work, 1 ), ( Work, 2 ), ( Work, 2 ) ]
        ]


countdownTo : Int -> List ( Int, Cue )
countdownTo second =
    List.range (second - 5) (second - 1) |> List.map (\time -> ( time, Countdown ))


{-| The second each cue sounds at.
-}
cues : Format -> List ( Int, Cue )
cues format =
    let
        timeline : Timeline
        timeline =
            Timeline.fromFormat format
    in
    List.range 1 (Timeline.end timeline // 1000)
        |> List.filterMap
            (\second ->
                Timeline.cueBetween ((second - 1) * 1000) (second * 1000) timeline
                    |> Maybe.map (Tuple.pair second)
            )
