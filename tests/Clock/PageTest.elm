module Clock.PageTest exposing (suite)

import Clock.Clock as Clock exposing (VideoState(..))
import Clock.Notification as Notification exposing (Notification)
import Clock.Page as Page exposing (Effect(..), Model, Msg(..))
import Clock.Timeline exposing (Cue(..))
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Exercises.Video as Video
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import List.Extra as List
import NonEmpty exposing (NonEmpty)
import Samples
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Time
import Timer.Format as Format exposing (Format(..), TimedRounds(..))
import Wiki.Links as Links
import Workouts.Attempt as Attempt exposing (Attempt, Change(..))
import Workouts.Block as Block exposing (Kind(..), MainKind(..))
import Workouts.BlockResult as BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription
import Workouts.Score exposing (Score(..))
import Workouts.Set as Set exposing (Load(..), Set, Target(..))
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Clock.Page"
        [ Test.test "a video moves the clock, also back, and its end ends the block" <|
            \() ->
                let
                    playing : Model
                    playing =
                        Clock.runBlocks someWorkout ( followAlong, [ twentyOneFifteenNine ] ) |> press (videoAt 90 VideoPlaying)

                    score : Model -> Maybe Score
                    score =
                        Clock.doneBlock >> Maybe.map (.result >> .score)
                in
                Expect.all
                    [ \() -> Clock.runBlocks someWorkout ( followAlong, [] ) |> score |> Expect.equal Nothing
                    , \() -> score playing |> Expect.equal (Just (StoppedEarly { seconds = 90, rounds = 0 }))
                    , \() -> playing |> press (videoAt 0 VideoPaused) |> score |> Expect.equal (Just (StoppedEarly { seconds = 90, rounds = 0 }))
                    , \() -> playing |> press (videoAt 600 VideoPlaying) |> shows [ "Well done!", "10:00", "Next: Metcon" ]
                    , \() -> playing |> press (videoAt 598 VideoEnded) |> press (videoAt 5 VideoPlaying) |> press VideoFailed |> score |> Expect.equal (Just Completed)
                    , \() -> playing |> press NextBlockPressed |> Expect.equal playing
                    , \() -> playing |> press VideoFailed |> shows [ "This video cannot play now.", "Next: Metcon" ]
                    , \() -> ( Clock.needsTicks playing, Clock.notification Nothing playing ) |> Expect.equal ( False, Nothing )
                    ]
                    ()
        , Test.test "the clock waits for the video beside it, and then goes on by itself" <|
            \() ->
                let
                    waiting : Model
                    waiting =
                        Clock.runBlocks { someWorkout | video = Video.fromId "LxzLP2GQjNQ" } ( amrap, [] )

                    playing : Model
                    playing =
                        press (videoAt 0 VideoPlaying) waiting
                in
                Expect.all
                    [ \() -> List.map Clock.needsTicks [ waiting, press (videoAt 0 VideoPaused) waiting ] |> Expect.equal [ False, False ]
                    , \() -> List.map Clock.needsTicks [ playing, press ResumePressed waiting, press (videoAt 5 VideoPaused) playing ] |> Expect.equal [ True, True, True ]
                    , \() -> playing |> press PausePressed |> press (videoAt 5 VideoPlaying) |> Clock.needsTicks |> Expect.equal False
                    , \() -> waiting |> press CloseVideoPressed |> Clock.needsTicks |> Expect.equal True
                    , \() -> waiting |> press VideoFailed |> shows [ "This video cannot play now.", "Pause" ]
                    ]
                    ()
        , Test.test "another clock may take its place only when nothing is lost" <|
            \() ->
                let
                    finished : Model
                    finished =
                        Clock.runBlocks someWorkout ( amrap, [] ) |> press (tickAt 0) |> press (tickAt 1300)
                in
                [ after 7 fran
                , Clock.runBlocks someWorkout ( followAlong, [] )
                , Clock.runBlocks someWorkout ( followAlong, [] ) |> press (videoAt 5 VideoPaused)
                , Clock.runBlocks someWorkout ( squatsPushUpsAndRest, [ twentyOneFifteenNine ] ) |> press (tickAt 0) |> press (tickAt 400) |> press NextBlockPressed
                , after 75 fran |> press PausePressed
                , after 700 fran
                , Clock.runBlocks someWorkout ( squatsPushUpsAndRest, [ twentyOneFifteenNine ] ) |> press (tickAt 0) |> press (tickAt 400)
                , finished
                , finished |> press (NumberTyped "0")
                ]
                    |> List.map Clock.wouldLoseSomething
                    |> Expect.equal [ False, False, True, True, True, False, True, True, False ]
        , Test.test "counts down while getting ready" <|
            \() -> after 7 fran |> shows [ "Get ready", "0:03" ]
        , Test.test "counts up for time, under the cap, and says which round you are in" <|
            \() -> after 75 fran |> press RoundDone |> shows [ "Work", "1:05", "Cap 10:00", "Round 2 of 3" ]
        , Test.test "the last round of a workout for time stops the clock" <|
            \() ->
                after 75 fran
                    |> press RoundDone
                    |> press RoundDone
                    |> Page.update RoundDone
                    |> Expect.all
                        [ Tuple.second >> Expect.equal (PlayCue Finished)
                        , Tuple.first >> shows [ "Well done!", "1:05", "3 of 3 rounds" ]
                        ]
        , Test.test "the cap ends a workout for time that is not done" <|
            \() -> after 9999 fran |> shows [ "Time cap", "10:00", "0 of 3 rounds" ]
        , Test.test "does not count rounds when there is only one" <|
            \() -> after 75 (ForTime { rounds = 1, rests = Format.noRest, capSeconds = 600 }) |> html |> Query.hasNot [ Selector.text "Round 1" ]
        , Test.test "counts AMRAP rounds without limit" <|
            \() ->
                after 10 (Amrap { seconds = 60 })
                    |> press RoundDone
                    |> press RoundDone
                    |> shows [ "1:00", "Round 3" ]
        , Test.test "a round goes on after a rest in an AMRAP with rest, and its split is without that rest" <|
            \() ->
                let
                    started : Model
                    started =
                        after 50 (AmrapWithRest { times = 3, workSeconds = 60, restSeconds = 30 }) |> press RoundDone
                in
                Expect.all
                    [ press (tickAt 75) >> shows [ "Rest", "0:25", "Round 2: go on where you stopped" ]
                    , press (tickAt 110) >> press RoundDone >> .splits >> Expect.equal [ 40, 30 ]
                    , press (tickAt 75) >> press RoundDone >> press RoundDone >> Expect.all [ shows [ "Rest", "0:25", "Round 3 is next" ], .splits >> Expect.equal [ 40, 20 ] ]
                    , press (tickAt 9999) >> shows [ "Well done!", "4:00", "1 round done" ]
                    ]
                    started
        , Test.test "shows rest and the round after it" <|
            \() -> after 32 Format.tabata |> shows [ "Rest", "0:08", "Round 2 of 8 is next" ]
        , Test.test "counts a rest after each round, but not after the last" <|
            \() ->
                let
                    resting : Model
                    resting =
                        after 40 (OwnPace EndedByAthlete { rounds = 2, rests = ( 60, [] ), capSeconds = 600 }) |> press RoundDone
                in
                resting
                    |> Expect.all
                        [ shows [ "Rest", "1:00", "Round 2 of 2 is next", "Total 0:30 · Cap 10:00" ]
                        , press RoundDone >> Expect.equal resting
                        , press (tickAt 125) >> shows [ "Work", "0:25", "Total 1:55 · Cap 10:00" ]
                        , press (tickAt 125) >> press RoundDone >> shows [ "Well done!", "2 of 2 rounds", "Splits: 0:30, 0:25" ]
                        ]
        , Test.test "ends a round that is only a time by itself, and waits for the others" <|
            \() ->
                holdsAt 15
                    |> Expect.all
                        [ shows [ "Work", "0:05", "Round 1 of 4", "Round done" ]
                        , press (tickAt 25) >> shows [ "Rest", "0:25", "Round 2 of 4 is next" ]
                        , press (tickAt 70) >> shows [ "Work", "0:20", "Round 2 of 4" ]
                        , press (tickAt 70) >> press RoundDone >> press (tickAt 105) >> shows [ "Work", "0:05", "Round 3 of 4" ]
                        , press (tickAt 70) >> press RoundDone >> press (tickAt 200) >> shows [ "Well done!", "4 of 4 rounds", "Splits: 0:10, 0:20, 0:10, 0:10" ]
                        ]
        , Test.test "a round that is only a time can end early, and what comes after it comes sooner" <|
            \() ->
                holdsAt 50
                    |> press RoundDone
                    |> press (tickAt 84)
                    |> press RoundDone
                    |> Expect.all
                        [ shows [ "Rest", "0:30", "Round 4 of 4 is next" ]
                        , press (tickAt 124) >> shows [ "Well done!", "Splits: 0:10, 0:00, 0:04, 0:10" ]
                        ]
        , Test.test "the cap ends a block before the rounds that the clock would end" <|
            \() ->
                Clock.runBlocks someWorkout ( holdsWithin 15, [] )
                    |> press (tickAt 0)
                    |> press (tickAt 99)
                    |> Expect.all [ shows [ "Time cap", "1 of 4 rounds" ], .elapsedMillis >> Expect.equal 25000 ]
        , Test.test "rests only after the rounds that have a rest, and counts it towards a time" <|
            \() ->
                after 40 (ForTime { rounds = 3, rests = ( 0, [ 60 ] ), capSeconds = 600 })
                    |> press RoundDone
                    |> Expect.all
                        [ shows [ "Work", "0:30", "Round 2 of 3" ]
                        , press (tickAt 70) >> press RoundDone >> shows [ "Rest", "1:00", "Round 3 of 3 is next" ]
                        , press (tickAt 70) >> press RoundDone >> press (tickAt 140) >> press RoundDone >> shows [ "Well done!", "2:10", "Splits: 0:30, 0:30, 0:10" ]
                        ]
        , Test.fuzz withClock "shows what to do in the first round" <|
            \attempt ->
                Clock.runBlocks someWorkout ( attempt, [] )
                    |> shows (Prescription.roundRows 1 (Attempt.prescriptionToDo attempt) |> List.concatMap (\row -> [ Prescription.amountWithLoad row, Set.name row ]))
        , Test.test "shows only the reps of the round you are in" <|
            \() ->
                afterARound twentyOneFifteenNine
                    |> Expect.all
                        [ shows [ "15" ]
                        , html >> Query.hasNot [ Selector.text "21" ]
                        ]
        , Test.fuzz2 withClock (Fuzz.list Fuzzers.attempt) "goes on to the next block when one is over" <|
            \next later ->
                Clock.runBlocks someWorkout ( twentyOneFifteenNine, next :: later )
                    |> press (tickAt 0)
                    |> press (tickAt 9999)
                    |> Expect.all
                        [ shows [ "Next: " ++ Block.kindName next.block.kind ]
                        , press NextBlockPressed >> shows [ "Get ready" ]
                        ]
        , Test.fuzz Fuzzers.attempt "a block can be skipped, but only while paused" <|
            \next ->
                Clock.runBlocks someWorkout ( twentyOneFifteenNine, [ next ] )
                    |> press (tickAt 0)
                    |> press (tickAt 9)
                    |> Expect.all
                        [ \running -> running |> press NextBlockPressed |> Expect.equal running
                        , press PausePressed
                            >> press NextBlockPressed
                            >> Expect.equal (Clock.runBlocks someWorkout ( next, [] ))
                        ]
        , Test.test "ends with a score for every block, and whether it was Rx" <|
            \() ->
                Clock.runBlocks someWorkout ( heavyDeadlifts, [ twentyOneFifteenNine ] )
                    |> press (tickAt 0)
                    |> press (tickAt 9999)
                    |> press (NumberTyped "102.5")
                    |> press NextBlockPressed
                    |> press (tickAt 0)
                    |> press (tickAt 100)
                    |> press RoundDone
                    |> press (tickAt 9999)
                    |> press (NumberTyped "7")
                    |> shows [ "102.5 kg, Scaled", "Cap at 1 round + 7, Rx" ]
        , Test.test "asks for the heaviest load only while a set still has one" <|
            \() ->
                let
                    afterSubstituteIn : List Set -> Model
                    afterSubstituteIn sets =
                        Clock.runBlocks someWorkout
                            ( Block.unnamed (Main Strength) { format = Emom { rounds = 5, everySeconds = 120 }, rounds = ( sets, [] ) }
                                |> Attempt.start (always Nothing) [ ( Exercises.gobletSquat, SubstituteWith 1 Exercises.airSquat ) ]
                            , []
                            )
                            |> press (tickAt 0)
                            |> press (tickAt 9999)

                    heavy : Exercise -> Set
                    heavy =
                        Set.reps 5 >> Set.lifting Heavy
                in
                Expect.all
                    [ \() -> afterSubstituteIn [ heavy Exercises.gobletSquat ] |> Expect.all [ shows [ "Completed, Scaled" ], html >> Query.hasNot [ Selector.text "Heaviest load, kg" ] ]
                    , \() -> afterSubstituteIn [ heavy Exercises.gobletSquat, heavy Exercises.deadlift ] |> shows [ "Heaviest load, kg" ]
                    ]
                    ()
        , Test.test "a block that you stop halfway has a result too" <|
            \() ->
                afterARound twentyOneFifteenNine
                    |> press (tickAt 100)
                    |> press PausePressed
                    |> Clock.doneBlock
                    |> Maybe.map (\{ startedAt, result, splits } -> ( Time.posixToMillis startedAt, BlockResult.describe result, splits ))
                    |> Expect.equal (Just ( 0, "Stopped at 1:30, after 1 round", [ 20 ] ))
        , Test.fuzz messages "never has more than a minute of work that is not saved" <|
            \msgs ->
                let
                    followed : { clock : Model, saved : Maybe BlockResult }
                    followed =
                        List.foldl
                            (\msg { clock, saved } ->
                                let
                                    next : Model
                                    next =
                                        press msg clock
                                in
                                { clock = next
                                , saved =
                                    if Clock.hasMoreToSave { before = clock } next then
                                        Clock.doneBlock next |> Maybe.map .result

                                    else
                                        saved
                                }
                            )
                            { clock = Clock.runBlocks someWorkout ( twentyOneFifteenNine, [] ), saved = Nothing }
                            msgs
                in
                case ( followed.saved |> Maybe.map .score, Clock.doneBlock followed.clock |> Maybe.map (.result >> .score) ) of
                    ( Just (StoppedEarly saved), Just (StoppedEarly now) ) ->
                        ( now.rounds, now.seconds - saved.seconds < 60 ) |> Expect.equal ( saved.rounds, True )

                    ( Nothing, Just (StoppedEarly { seconds }) ) ->
                        seconds |> Expect.lessThan 60

                    ( saved, now ) ->
                        saved |> Expect.equal now
        , Test.test "a workout is done when its last block is over, not before" <|
            \() ->
                Clock.runBlocks someWorkout ( heavyDeadlifts, [ twentyOneFifteenNine ] )
                    |> press (tickAt 0)
                    |> press (tickAt 9999)
                    |> Expect.all
                        [ Clock.finishedWorkout >> Expect.equal Nothing
                        , press NextBlockPressed >> Clock.finishedWorkout >> Expect.equal Nothing
                        , press NextBlockPressed >> press (tickAt 0) >> press (tickAt 9999) >> Clock.finishedWorkout >> Expect.equal (Just someWorkout)
                        ]
        , Test.fuzz (Fuzz.oneOfValues [ Set.reps 5 Exercises.pullUp, Set.reps 5 Exercises.deadlift |> Set.lifting Heavy ]) "is not completed when the cap comes before the last round" <|
            \set ->
                Clock.runBlocks someWorkout ( strengthWithRest set, [] )
                    |> press (tickAt 0)
                    |> press (tickAt 40)
                    |> press RoundDone
                    |> press (tickAt 9999)
                    |> shows [ "Time cap", "Cap at 1 round, Rx" ]
        , Test.test "time does not pass while paused" <|
            \() ->
                after 20 fran
                    |> press PausePressed
                    |> press (tickAt 500)
                    |> press ResumePressed
                    |> press (tickAt 1000)
                    |> press (tickAt 1005)
                    |> shows [ "0:15" ]
        , Test.fuzz2 startedClock messages "never counts more rounds than there are, and stops for good" <|
            \started msgs ->
                let
                    model : Model
                    model =
                        List.foldl press started (msgs ++ [ ResumePressed, tickAt 0, tickAt 99999 ])
                in
                Expect.all
                    [ Clock.needsTicks >> Expect.equal False
                    , \over ->
                        case Format.fixedRoundCount (Clock.formatOf over) of
                            Just rounds ->
                                Clock.roundsDone over |> Expect.atMost rounds

                            Nothing ->
                                Expect.pass
                    , \over -> List.foldl press over msgs |> (\later -> { later | typed = over.typed }) |> Expect.equal over
                    ]
                    model
        , Test.fuzz3 startedClock (Fuzz.intRange 0 300) (Fuzz.floatRange 0 0.999) "the phone knows what the clock will show until its end" <|
            \started now fraction ->
                let
                    clock : Model
                    clock =
                        started |> press (tickAt 0) |> press (tickAt now)
                in
                case Clock.notification Nothing clock of
                    Just (Notification.Ticking { readings, endsAt }) ->
                        let
                            later : Int
                            later =
                                now * 1000 + floor (fraction * toFloat (Time.posixToMillis endsAt - now * 1000))
                        in
                        case readings |> List.filter (\{ from } -> Time.posixToMillis from <= later) |> List.last of
                            Just { title, detail, zero, countsDown } ->
                                clock
                                    |> press (Ticked (Time.millisToPosix later))
                                    |> Expect.all
                                        [ shows (String.split " · " title ++ [ Format.clockTime (secondsAt later zero countsDown) ])
                                        , \then_ -> Clock.currentSegment then_ |> Maybe.map (\segment -> Clock.setsText segment then_ |> String.join " · ") |> Expect.equal (Just detail)
                                        , Clock.notification Nothing >> Expect.equal (Clock.notification Nothing clock)
                                        ]

                            Nothing ->
                                Expect.fail "The phone has nothing to show."

                    _ ->
                        Clock.needsTicks clock |> Expect.equal False
        , Test.test "the bar and the phone say what to do in this round, and after a rest" <|
            \() ->
                Expect.all
                    [ \() -> afterARound twentyOneFifteenNine |> barShows [ "Work", "15 Thrusters" ]
                    , \() -> afterARound (strengthWithRest (Set.reps 5 Exercises.pullUp)) |> barShows [ "Rest", "Next: 5 Pull-ups" ]
                    , \() -> after 30 fran |> press PausePressed |> barShows [ "Work", "0:20" ]
                    , \() ->
                        afterARound twentyOneFifteenNine
                            |> press PausePressed
                            |> Clock.notification Nothing
                            |> pausedShows [ "Work · Round 2 of 3", "15 Thrusters", "0:20" ]
                    ]
                    ()
        , Test.test "an EMOM can have rest rounds, and says what the next round is" <|
            \() ->
                let
                    at : Int -> Model
                    at second =
                        Clock.runBlocks someWorkout ( squatsPushUpsAndRest, [] ) |> press (tickAt 0) |> press (tickAt second)
                in
                Expect.all
                    [ \() -> at 30 |> shows [ "Work", "0:40", "Round 1 of 6", "Air squats", "Next: Max Push-ups" ]
                    , \() -> at 80 |> shows [ "Work", "0:50", "Round 2 of 6", "Push-ups", "Next: rest" ]
                    , \() -> at 140 |> shows [ "Rest", "0:50", "Round 4 of 6 is next", "Air squats" ]
                    , \() -> at 320 |> html |> Query.hasNot [ Selector.text "ext" ]
                    ]
                    ()
        , Test.test "the phone keeps what it shows until the first tick" <|
            \() ->
                let
                    paused : Model
                    paused =
                        after 20 fran |> press PausePressed

                    before : Maybe Notification
                    before =
                        Clock.notification Nothing paused
                in
                press ResumePressed paused |> Clock.notification before |> Expect.equal before
        , Test.test "a press on the phone counts from when it was made, though the app may be slow" <|
            \() ->
                after 20 fran
                    |> press (PausePressedOnPhone (Time.millisToPosix 50000))
                    |> Expect.all
                        [ shows [ "0:40", "Resume" ]
                        , press (ResumePressedOnPhone (Time.millisToPosix 100000)) >> press (tickAt 105) >> shows [ "0:45", "Pause" ]
                        ]
        , Test.test "a round done on the phone ends when it was pressed, and only once" <|
            \() ->
                let
                    roundDone : Int -> Int -> Msg
                    roundDone second round =
                        RoundDonePressedOnPhone { at = Time.millisToPosix (second * 1000), round = round }
                in
                after 20 (Amrap { seconds = 600 })
                    |> press (roundDone 50 1)
                    |> Expect.all
                        [ .splits >> Expect.equal [ 40 ]
                        , press (roundDone 51 1) >> .splits >> Expect.equal [ 40 ]
                        , press (roundDone 70 2) >> .splits >> Expect.equal [ 40, 20 ]
                        , press (tickAt 60) >> press (roundDone 55 2) >> press (tickAt 70) >> shows [ "9:00", "Round 3" ]
                        ]
        , Test.fuzz2 Fuzzers.format messages "a press on the phone never does the opposite" <|
            \format msgs ->
                let
                    model : Model
                    model =
                        List.foldl press (Clock.runTimer format) msgs
                in
                Expect.all
                    [ press (PausePressedOnPhone (Time.millisToPosix 0)) >> Clock.needsTicks >> Expect.equal False
                    , press (ResumePressedOnPhone (Time.millisToPosix 0)) >> press ResumePressed >> Clock.needsTicks >> Expect.equal (Clock.needsTicks (press ResumePressed model))
                    ]
                    model
        ]


pausedShows : List String -> Maybe Notification -> Expect.Expectation
pausedShows expected notification =
    case notification of
        Just (Notification.Paused { from, title, detail, zero, countsDown }) ->
            [ title, detail, Format.clockTime (secondsAt (Time.posixToMillis from) zero countsDown) ] |> Expect.equal expected

        _ ->
            Expect.fail "The clock is not paused."


secondsAt : Int -> Time.Posix -> Bool -> Int
secondsAt now zero countsDown =
    if countsDown then
        (Time.posixToMillis zero - now + 999) // 1000

    else
        (now - Time.posixToMillis zero) // 1000


fran : Format
fran =
    ForTime { rounds = 3, rests = Format.noRest, capSeconds = 600 }


someWorkout : Workout
someWorkout =
    Samples.workout "test" ( twentyOneFifteenNine.block, [] )


twentyOneFifteenNine : Attempt
twentyOneFifteenNine =
    Block.unnamed (Main Metcon)
        { format = fran
        , rounds = ( [ Set.reps 21 Exercises.thruster ], [ [ Set.reps 15 Exercises.thruster ], [ Set.reps 9 Exercises.thruster ] ] )
        }
        |> Samples.attempt


amrap : Attempt
amrap =
    Block.unnamed (Main Metcon) { format = Amrap { seconds = 1200 }, rounds = ( [ Set.reps 5 Exercises.pullUp ], [] ) }
        |> Samples.attempt


squatsPushUpsAndRest : Attempt
squatsPushUpsAndRest =
    Block.unnamed (Main Metcon)
        { format = Emom { rounds = 6, everySeconds = 60 }
        , rounds = ( [ Set.doing AsManyAsYouCan Exercises.airSquat ], [ [ Set.doing AsManyAsYouCan Exercises.pushUp ], [] ] )
        }
        |> Samples.attempt


strengthWithRest : Set -> Attempt
strengthWithRest set =
    Block.unnamed (Main Strength)
        { format = OwnPace EndedByAthlete { rounds = 4, rests = ( 90, [] ), capSeconds = 480 }
        , rounds = ( [ set ], [] )
        }
        |> Samples.attempt


holdsAt : Int -> Model
holdsAt second =
    Clock.runBlocks someWorkout ( holdsWithin 600, [] ) |> press (tickAt 0) |> press (tickAt second)


{-| A hold, repetitions, and two more holds.
-}
holdsWithin : Int -> Attempt
holdsWithin capSeconds =
    withTimedRounds { rounds = 4, rests = ( 30, [] ), capSeconds = capSeconds }
        ( [ Set.doing (Seconds 10) Exercises.plank ], [ [ Set.reps 5 Exercises.pullUp ], [ Set.doing (Seconds 10) Exercises.plank ], [ Set.doing (Seconds 10) Exercises.plank ] ] )


withTimedRounds : Format.CappedRounds -> NonEmpty Prescription.Round -> Attempt
withTimedRounds settings rounds =
    Block.unnamed (Main Strength) { format = OwnPace EndedByClock settings, rounds = rounds } |> Samples.attempt


startedClock : Fuzzer Model
startedClock =
    Fuzz.oneOf [ Fuzz.map Clock.runTimer Fuzzers.format, holdClock ]


{-| In a workout of its own, as only a set says how long a hold takes.
-}
holdClock : Fuzzer Model
holdClock =
    Fuzz.map4
        (\count rest capSeconds rounds ->
            Clock.runBlocks someWorkout ( withTimedRounds { rounds = count, rests = ( rest, [] ), capSeconds = capSeconds } rounds, [] )
        )
        (Fuzz.intRange 1 9)
        (Fuzz.intRange 0 40)
        (Fuzz.intRange 1 400)
        (Fuzz.map2 Tuple.pair holdOrReps (Fuzz.listOfLengthBetween 0 3 holdOrReps))


holdOrReps : Fuzzer Prescription.Round
holdOrReps =
    Fuzz.oneOf
        [ Fuzz.intRange 1 40 |> Fuzz.map (\seconds -> [ Set.doing (Seconds seconds) Exercises.plank ])
        , Fuzz.constant [ Set.reps 5 Exercises.pullUp ]
        ]


heavyDeadlifts : Attempt
heavyDeadlifts =
    Block.unnamed (Main Strength) { format = Emom { rounds = 5, everySeconds = 120 }, rounds = ( [ Set.reps 5 Exercises.deadlift |> Set.lifting Heavy ], [] ) }
        |> Attempt.start (always Nothing) [ ( Exercises.deadlift, Lighter ) ]


after : Int -> Format -> Model
after seconds format =
    Clock.runTimer format |> press (tickAt 0) |> press (tickAt seconds)


afterARound : Attempt -> Model
afterARound attempt =
    Clock.runBlocks someWorkout ( attempt, [] ) |> press (tickAt 0) |> press (tickAt 30) |> press RoundDone


press : Msg -> Model -> Model
press msg =
    Page.update msg >> Tuple.first


tickAt : Int -> Msg
tickAt second =
    Ticked (Time.millisToPosix (second * 1000))


barShows : List String -> Model -> Expect.Expectation
barShows texts model =
    Page.viewBar model |> Query.fromHtml |> Query.has (List.map Selector.text texts)


html : Model -> Query.Single Msg
html =
    Page.view (Links.fromNames []) >> Query.fromHtml


shows : List String -> Model -> Expect.Expectation
shows texts model =
    html model
        |> Query.has (List.map Selector.text texts)


withClock : Fuzzer Attempt
withClock =
    Fuzzers.attempt |> Fuzz.filter (\{ block } -> not (Format.isFollowAlong block.prescription.format))


messages : Fuzzer (List Msg)
messages =
    Fuzz.list
        (Fuzz.oneOf
            [ Fuzz.map tickAt (Fuzz.intRange 0 3000)
            , Fuzz.oneOfValues [ PausePressed, ResumePressed, RoundDone, NextBlockPressed, NumberTyped "5" ]
            ]
        )


followAlong : Attempt
followAlong =
    Samples.attempt (Block.unnamed (Main Flow) (Samples.followAlong []))


videoAt : Float -> VideoState -> Msg
videoAt seconds state =
    VideoMoved { at = Time.millisToPosix 0, seconds = seconds, state = state }
