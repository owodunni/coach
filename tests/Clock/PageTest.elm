module Clock.PageTest exposing (suite)

import Clock.Page as Page exposing (Effect(..), Model, Msg(..))
import Clock.Timeline exposing (Cue(..))
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Time
import Timer.Format as Format exposing (Format(..))
import Workouts.Part as Part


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
        , Test.fuzz Fuzzers.part "shows what to do" <|
            \{ format, movements } ->
                Page.init format movements []
                    |> shows (List.concatMap (\{ dose, exercise } -> [ dose, exercise.name ]) movements)
        , Test.fuzz2 Fuzzers.part (Fuzz.list Fuzzers.part) "goes on to the next part when one is over" <|
            \next later ->
                Page.init fran [] (next :: later)
                    |> press (tickAt 0)
                    |> press (tickAt 9999)
                    |> Expect.all
                        [ shows [ "Next: " ++ Part.kindName next.kind ]
                        , press NextPartPressed >> Expect.equal (Page.init next.format next.movements later)
                        ]
        , Test.fuzz Fuzzers.part "a part can be skipped, but only while paused" <|
            \next ->
                Page.init fran [] [ next ]
                    |> press (tickAt 0)
                    |> press (tickAt 20)
                    |> Expect.all
                        [ \running -> running |> press NextPartPressed |> Expect.equal running
                        , press PausePressed
                            >> press NextPartPressed
                            >> Expect.equal (Page.init next.format next.movements [])
                        ]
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
                        List.foldl press (Page.init format [] []) (msgs ++ [ ResumePressed, tickAt 0, tickAt 99999 ])
                in
                Expect.all
                    [ Page.isTicking >> Expect.equal False
                    , \over ->
                        case format of
                            ForTime { rounds } ->
                                over.roundsDone |> Expect.atMost rounds

                            _ ->
                                Expect.pass
                    , \over -> List.foldl press over msgs |> Expect.equal over
                    ]
                    model
        ]


fran : Format
fran =
    ForTime { rounds = 3, capSeconds = 600 }


after : Int -> Format -> Model
after seconds format =
    Page.init format [] [] |> press (tickAt 0) |> press (tickAt seconds)


press : Msg -> Model -> Model
press msg =
    Page.update msg >> Tuple.first


tickAt : Int -> Msg
tickAt second =
    Ticked (Time.millisToPosix (second * 1000))


shows : List String -> Model -> Expect.Expectation
shows texts model =
    Page.view model
        |> Query.fromHtml
        |> Query.has (List.map Selector.text texts)


messages : Fuzzer (List Msg)
messages =
    Fuzz.list
        (Fuzz.oneOf
            [ Fuzz.map tickAt (Fuzz.intRange 0 3000)
            , Fuzz.oneOfValues [ PausePressed, ResumePressed, RoundDone, NextPartPressed ]
            ]
        )
