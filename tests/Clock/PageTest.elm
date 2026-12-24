module Clock.PageTest exposing (suite)

import Clock.Notification as Notification exposing (Count(..), Notification, Press(..))
import Clock.Page as Page exposing (Effect(..), Model, Msg(..))
import Clock.Timeline exposing (Cue(..))
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Time
import Timer.Format as Format exposing (Format(..))
import Wiki.Links as Links
import Workouts.Attempt as Attempt exposing (Attempt, Change(..))
import Workouts.Block as Block exposing (Kind(..), MainKind(..))
import Workouts.Prescription as Prescription
import Workouts.Set as Set exposing (Load(..), Set)


suite : Test
suite =
    Test.describe "Clock.Page"
        [ Test.test "counts down while getting ready" <|
            \() -> after 7 fran |> shows [ "Get ready", "0:03" ]
        , Test.test "counts up for time, and rounds down as they are done" <|
            \() -> after 75 fran |> press RoundDone |> shows [ "Work", "1:05", "2 rounds left" ]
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
        , Test.test "counts AMRAP rounds without limit" <|
            \() ->
                after 10 (Amrap { seconds = 60 })
                    |> press RoundDone
                    |> press RoundDone
                    |> shows [ "1:00", "2 rounds done" ]
        , Test.test "shows rest and the rounds left after it" <|
            \() -> after 32 Format.tabata |> shows [ "Rest", "0:08", "7 rounds left" ]
        , Test.test "counts a rest after each round, but not after the last" <|
            \() ->
                let
                    resting : Model
                    resting =
                        after 40 (RoundsWithRest { rounds = 2, restSeconds = 60, capSeconds = 600 }) |> press RoundDone
                in
                resting
                    |> Expect.all
                        [ shows [ "Rest", "1:00", "Last round" ]
                        , press RoundDone >> Expect.equal resting
                        , press (tickAt 125) >> shows [ "Work", "1:55" ]
                        , press (tickAt 125) >> press RoundDone >> shows [ "Well done!", "2 of 2 rounds", "Splits: 0:30, 0:25" ]
                        ]
        , Test.fuzz Fuzzers.attempt "shows what to do in the first round" <|
            \attempt ->
                Page.runBlocks ( attempt, [] )
                    |> shows (Prescription.roundRows 1 (Attempt.prescriptionToDo attempt) |> List.concatMap (\row -> [ Prescription.amountWithLoad row, Set.name row ]))
        , Test.test "shows only the reps of the round you are in" <|
            \() ->
                Page.runBlocks ( twentyOneFifteenNine, [] )
                    |> press (tickAt 0)
                    |> press (tickAt 30)
                    |> press RoundDone
                    |> Expect.all
                        [ shows [ "15" ]
                        , Page.view (Links.fromNames []) >> Query.fromHtml >> Query.hasNot [ Selector.text "21" ]
                        ]
        , Test.fuzz2 Fuzzers.attempt (Fuzz.list Fuzzers.attempt) "goes on to the next block when one is over" <|
            \next later ->
                Page.runBlocks ( twentyOneFifteenNine, next :: later )
                    |> press (tickAt 0)
                    |> press (tickAt 9999)
                    |> Expect.all
                        [ shows [ "Next: " ++ Block.kindName next.block.kind ]
                        , press NextBlockPressed >> shows [ "Get ready" ]
                        ]
        , Test.fuzz Fuzzers.attempt "a block can be skipped, but only while paused" <|
            \next ->
                Page.runBlocks ( twentyOneFifteenNine, [ next ] )
                    |> press (tickAt 0)
                    |> press (tickAt 20)
                    |> Expect.all
                        [ \running -> running |> press NextBlockPressed |> Expect.equal running
                        , press PausePressed
                            >> press NextBlockPressed
                            >> Expect.equal (Page.runBlocks ( next, [] ))
                        ]
        , Test.test "ends with a score for every block, and whether it was Rx" <|
            \() ->
                Page.runBlocks ( heavyDeadlifts, [ twentyOneFifteenNine ] )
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
        , Test.fuzz (Fuzz.oneOfValues [ Set.reps 5 Exercises.pullUp, Set.reps 5 Exercises.deadlift |> Set.lifting Heavy ]) "is not completed when the cap comes before the last round" <|
            \set ->
                Page.runBlocks ( strengthWithRest set, [] )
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
        , Test.fuzz2 Fuzzers.format messages "never counts more rounds than there are, and stops for good" <|
            \format msgs ->
                let
                    model : Model
                    model =
                        List.foldl press (Page.runTimer format) (msgs ++ [ ResumePressed, tickAt 0, tickAt 99999 ])
                in
                Expect.all
                    [ Page.isTicking >> Expect.equal False
                    , \over ->
                        case Format.fixedRoundCount format of
                            Just rounds ->
                                Page.roundsDone over |> Expect.atMost rounds

                            Nothing ->
                                Expect.pass
                    , \over -> List.foldl press over msgs |> (\later -> { later | typed = over.typed }) |> Expect.equal over
                    ]
                    model
        , Test.fuzz3 Fuzzers.format (Fuzz.intRange 0 300) (Fuzz.floatRange 0 0.999) "the phone knows what the clock will show until its end" <|
            \format now fraction ->
                let
                    clock : Model
                    clock =
                        after now format
                in
                case Page.notification Nothing clock of
                    Just (Notification.Ticking { readings, endsAt }) ->
                        let
                            later : Int
                            later =
                                now * 1000 + floor (fraction * toFloat (Time.posixToMillis endsAt - now * 1000))
                        in
                        case readings |> List.filter (\{ from } -> Time.posixToMillis from <= later) |> List.reverse |> List.head of
                            Just { title, detail, count } ->
                                clock
                                    |> press (Ticked (Time.millisToPosix later))
                                    |> Expect.all
                                        [ shows [ title, detail, Format.clockTime (secondsAt later count) ]
                                        , Page.notification Nothing >> Expect.equal (Page.notification Nothing clock)
                                        ]

                            Nothing ->
                                Expect.fail "The phone has nothing to show."

                    _ ->
                        Page.isTicking clock |> Expect.equal False
        , Test.test "the phone hears when the athlete has ended a round" <|
            \() ->
                after 40 (RoundsWithRest { rounds = 2, restSeconds = 60, capSeconds = 600 })
                    |> press RoundDone
                    |> Page.notification Nothing
                    |> titlesAndCueTimes
                    |> Expect.equal ( [ "Get ready", "Work", "Rest", "Work" ], [ 5, 6, 7, 8, 9, 10, 35, 36, 37, 38, 39, 40, 95, 96, 97, 98, 99, 100, 605, 606, 607, 608, 609, 610 ] )
        , Test.test "the phone shows where a paused clock stands, and nothing once it is over" <|
            \() ->
                after 75 fran
                    |> Expect.all
                        [ press PausePressed
                            >> Page.notification Nothing
                            >> Expect.equal (Just (Notification.Paused { title = "Paused", detail = "Work · 1:05 · 3 rounds left" }))
                        , press (tickAt 9999) >> Page.notification Nothing >> Expect.equal Nothing
                        ]
        , Test.test "the bar and the phone say what to do in this round, and after a rest" <|
            \() ->
                let
                    working : Model
                    working =
                        Page.runBlocks ( twentyOneFifteenNine, [] ) |> press (tickAt 0) |> press (tickAt 30) |> press RoundDone

                    resting : Model
                    resting =
                        Page.runBlocks ( strengthWithRest (Set.reps 5 Exercises.pullUp), [] ) |> press (tickAt 0) |> press (tickAt 30) |> press RoundDone
                in
                Expect.all
                    [ \() -> working |> barShows [ "Work", "15 Thrusters" ]
                    , \() -> resting |> barShows [ "Rest", "Next: 5 Pull-ups" ]
                    , \() -> after 30 fran |> press PausePressed |> barShows [ "Work", "0:20" ]
                    , \() ->
                        working
                            |> press PausePressed
                            |> Page.notification Nothing
                            |> Expect.equal (Just (Notification.Paused { title = "Paused", detail = "Work · 0:20 · 15 Thrusters · 2 rounds left" }))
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
                        Page.notification Nothing paused
                in
                press ResumePressed paused |> Page.notification before |> Expect.equal before
        , Test.test "a press on the phone counts from when it was made, though the app may be slow" <|
            \() ->
                after 20 fran
                    |> press (PressedOnPhone Pause (Time.millisToPosix 50000))
                    |> Expect.all
                        [ shows [ "0:40", "Resume" ]
                        , press (PressedOnPhone Resume (Time.millisToPosix 100000)) >> press (tickAt 105) >> shows [ "0:45", "Pause" ]
                        ]
        , Test.fuzz2 Fuzzers.format messages "a press on the phone never does the opposite" <|
            \format msgs ->
                let
                    model : Model
                    model =
                        List.foldl press (Page.runTimer format) msgs
                in
                Expect.all
                    [ press (PressedOnPhone Pause (Time.millisToPosix 0)) >> Page.isTicking >> Expect.equal False
                    , press (PressedOnPhone Resume (Time.millisToPosix 0)) >> press ResumePressed >> Page.isTicking >> Expect.equal (Page.isTicking (press ResumePressed model))
                    ]
                    model
        ]


titlesAndCueTimes : Maybe Notification -> ( List String, List Int )
titlesAndCueTimes notification =
    case notification of
        Just (Notification.Ticking { readings, cues }) ->
            ( List.map .title readings, List.map (\( at, _ ) -> Time.posixToMillis at // 1000) cues )

        _ ->
            ( [], [] )


secondsAt : Int -> Count Time.Posix -> Int
secondsAt now count =
    case count of
        UpFrom moment ->
            (now - Time.posixToMillis moment) // 1000

        DownTo moment ->
            (Time.posixToMillis moment - now + 999) // 1000


fran : Format
fran =
    ForTime { rounds = 3, capSeconds = 600 }


twentyOneFifteenNine : Attempt
twentyOneFifteenNine =
    { block =
        Block.unnamed (Main Metcon)
            { format = fran
            , rounds = ( ( Set.reps 21 Exercises.thruster, [] ), [ ( Set.reps 15 Exercises.thruster, [] ), ( Set.reps 9 Exercises.thruster, [] ) ] )
            }
    , picks = []
    , changes = []
    }


strengthWithRest : Set -> Attempt
strengthWithRest set =
    { block =
        Block.unnamed (Main Strength)
            { format = RoundsWithRest { rounds = 4, restSeconds = 90, capSeconds = 480 }
            , rounds = ( ( set, [] ), [] )
            }
    , picks = []
    , changes = []
    }


heavyDeadlifts : Attempt
heavyDeadlifts =
    { block =
        Block.unnamed (Main Strength)
            { format = Emom { rounds = 5, everySeconds = 120 }
            , rounds = ( ( Set.reps 5 Exercises.deadlift |> Set.lifting Heavy, [] ), [] )
            }
    , picks = []
    , changes = [ ( Exercises.deadlift, Scale "lighter" ) ]
    }


after : Int -> Format -> Model
after seconds format =
    Page.runTimer format |> press (tickAt 0) |> press (tickAt seconds)


press : Msg -> Model -> Model
press msg =
    Page.update msg >> Tuple.first


tickAt : Int -> Msg
tickAt second =
    Ticked (Time.millisToPosix (second * 1000))


barShows : List String -> Model -> Expect.Expectation
barShows texts model =
    Page.viewBar model |> Query.fromHtml |> Query.has (List.map Selector.text texts)


shows : List String -> Model -> Expect.Expectation
shows texts model =
    Page.view (Links.fromNames []) model
        |> Query.fromHtml
        |> Query.has (List.map Selector.text texts)


messages : Fuzzer (List Msg)
messages =
    Fuzz.list
        (Fuzz.oneOf
            [ Fuzz.map tickAt (Fuzz.intRange 0 3000)
            , Fuzz.oneOfValues [ PausePressed, ResumePressed, RoundDone, NextBlockPressed, NumberTyped "5" ]
            ]
        )
