module Clock.TimelineTest exposing (suite)

import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Timeline)
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Timer.Format as Format exposing (Format(..))
import Workouts.Set as Set exposing (Target(..))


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
        , Test.fuzz3 Fuzzers.format (Fuzz.floatRange 0 0.999) (Fuzz.intRange 0 600) "ending a round adds no time and leaves no gaps" <|
            \format fraction restSeconds ->
                let
                    before : Timeline
                    before =
                        Timeline.fromFormat format

                    atMillis : Int
                    atMillis =
                        floor (fraction * toFloat (Timeline.durationMillis before))

                    after : Timeline
                    after =
                        Timeline.endRound { atMillis = atMillis, restSeconds = restSeconds } before
                in
                Expect.all
                    [ Timeline.durationMillis >> Expect.equal (Timeline.durationMillis before)
                    , Timeline.segmentAt atMillis >> Maybe.map (\segment -> segment.startMillis <= atMillis) >> Expect.equal (Just True)
                    , Timeline.finish (atMillis + 1) >> Timeline.durationMillis >> Expect.equal (atMillis + 1)
                    ]
                    after
        , Test.test "rests between rounds that the athlete ends, but not past the cap" <|
            \() ->
                Timeline.fromFormat (RoundsWithRest { rounds = 3, restSeconds = 60, capSeconds = 150 })
                    |> Timeline.endRound { atMillis = 40000, restSeconds = 60 }
                    |> Timeline.endRound { atMillis = 120000, restSeconds = 60 }
                    |> (\timeline -> List.filterMap (\second -> Timeline.segmentAt (second * 1000) timeline) [ 39, 40, 99, 100, 120, 159, 160 ])
                    |> List.map (\segment -> ( segment.phase, segment.round ))
                    |> Expect.equal [ ( Work, 1 ), ( Rest, 1 ), ( Rest, 1 ), ( Work, 2 ), ( Rest, 2 ), ( Rest, 2 ) ]
        , Test.test "beeps five seconds before the start and three before any other phase ends, then says what comes next" <|
            \() ->
                cuesBySecond (Intervals { rounds = 2, workSeconds = 20, restSeconds = 10 })
                    |> Expect.equal
                        (List.concat
                            [ countdown 5 10 ++ [ ( 10, Go ) ]
                            , countdown 3 30 ++ [ ( 30, RestNow ) ]
                            , countdown 3 40 ++ [ ( 40, Go ) ]
                            , countdown 3 60 ++ [ ( 60, Finished ) ]
                            ]
                        )
        , Test.test "goes from set to set when their times fill the work, and does not otherwise" <|
            \() ->
                let
                    phases : List Target -> List ( Phase, Maybe Int, Int )
                    phases targets =
                        { format = Intervals { rounds = 2, workSeconds = 90, restSeconds = 30 }
                        , rounds = targets |> List.map (\target -> Set.doing target Exercises.airSquat) |> NonEmpty.fromList |> Maybe.withDefault ( Set.reps 1 Exercises.airSquat, [] ) |> (\round -> ( round, [] ))
                        }
                            |> Timeline.fromPrescription
                            |> Timeline.segments
                            |> List.drop 1
                            |> List.map (\{ phase, set, startMillis, endMillis } -> ( phase, set, (endMillis - startMillis) // 1000 ))

                    whole : List ( Phase, Maybe Int, Int )
                    whole =
                        [ ( Work, Nothing, 90 ), ( Rest, Nothing, 30 ), ( Work, Nothing, 90 ) ]
                in
                [ phases [ Seconds 60, Seconds 30 ], phases [ Seconds 60, Seconds 20 ], phases [ Seconds 90, AsManyAsYouCan ], phases [ Seconds 90 ] ]
                    |> Expect.equal
                        [ [ ( Work, Just 1, 60 ), ( Work, Just 2, 30 ), ( Rest, Nothing, 30 ), ( Work, Just 1, 60 ), ( Work, Just 2, 30 ) ], whole, whole, whole ]
        , Test.test "an EMOM starts its rounds at a fixed time, and cannot know when the rest begins" <|
            \() ->
                [ 10, 129, 130, 249 ]
                    |> List.filterMap (\second -> Timeline.segmentAt (second * 1000) (Timeline.fromFormat (Emom { rounds = 2, everySeconds = 120 })))
                    |> List.map (\segment -> ( segment.phase, segment.round ))
                    |> Expect.equal [ ( Work, 1 ), ( Work, 1 ), ( Work, 2 ), ( Work, 2 ) ]
        ]


countdown : Int -> Int -> List ( Int, Cue )
countdown seconds second =
    List.range (second - seconds) (second - 1) |> List.map (\time -> ( time, Countdown ))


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
