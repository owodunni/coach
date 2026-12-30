module Today.SteeringTest exposing (suite)

import Date exposing (Date)
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import Id
import Samples
import Test exposing (Test)
import Time
import Today.History as History exposing (History)
import Today.LastDays as LastDays exposing (Day)
import Today.Steering as Steering
import Workouts.Attempt exposing (Attempt, Change(..))
import Workouts.Block as Block exposing (Kind(..), MainKind(..))
import Workouts.Results as Results exposing (Results)
import Workouts.Score exposing (Score(..))
import Workouts.Set as Set exposing (Load(..))
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.Steering"
        [ Test.fuzz2 Fuzzers.workouts (Fuzz.oneOfValues Exercises.all) "loses no workout, and has at least half of them in the better half" <|
            \workouts trained ->
                let
                    ( first, others ) =
                        betterHalfAfter (did 1 (attempt trained) Completed Results.none) workouts
                in
                Expect.all
                    [ \() -> List.sort (List.map (.id >> Id.toString) (first ++ others)) |> Expect.equal (List.sort (List.map (.id >> Id.toString) workouts))
                    , \() -> List.length first |> Expect.atLeast (List.length others)
                    ]
                    ()
        , Test.test "remembers three days, the last one best" <|
            \() ->
                [ [ ( 1, Exercises.pullUp ), ( 2, Exercises.airSquat ), ( 3, Exercises.run ) ]
                , [ ( 3, Exercises.pullUp ), ( 2, Exercises.airSquat ), ( 1, Exercises.run ) ]
                , [ ( 4, Exercises.run ), ( 3, Exercises.airSquat ) ]
                ]
                    |> List.map (List.foldl (\( daysAgo, exercise ) -> did daysAgo (attempt exercise) Completed) Results.none >> better)
                    |> Expect.equal [ [ "Air squats", "Run" ], [ "Pull-ups", "Air squats" ], [ "Pull-ups", "Run" ] ]
        , Test.test "prefers another duration, and not heavy again" <|
            \() ->
                let
                    run : Workout
                    run =
                        workout Exercises.run

                    heavyRun : Workout
                    heavyRun =
                        { run | blocks = ( Block.unnamed (Main Metcon) (Samples.amrap 600 [ Set.reps 10 Exercises.run |> Set.lifting Heavy ]), [] ) }

                    longRun : Workout
                    longRun =
                        { run | blocks = ( Block.unnamed (Main Metcon) (Samples.amrap 601 [ Set.reps 10 Exercises.run ]), [] ) }
                in
                [ longRun, heavyRun ]
                    |> List.map (\different -> betterHalfAfter (did 1 pullUps Completed Results.none) [ run, different ] == ( [ different ], [ run ] ))
                    |> Expect.equal [ True, True ]
        , Test.test "goes by the substitute that you did" <|
            \() ->
                did 1 { pullUps | changes = [ ( Exercises.pullUp, SubstituteWith 1 Exercises.airSquat ) ] } Completed Results.none
                    |> better
                    |> Expect.equal [ "Pull-ups", "Run" ]
        , Test.test "goes by the exercises that a follow-along says" <|
            \() ->
                did 1 (Samples.attempt (Block.unnamed (Main Metcon) (Samples.followAlong [ Exercises.pullUp ]))) Completed Results.none
                    |> better
                    |> Expect.equal [ "Air squats", "Run" ]
        , Test.test "goes by what Today showed yesterday, also when you skipped it, but not by what it showed before" <|
            \() ->
                [ 1, 2 ]
                    |> List.map
                        (\daysAgo ->
                            lastDays (History.recommend (Date.add Date.Days -daysAgo today) (workout Exercises.run) History.none) Results.none
                                |> Steering.trainedBefore
                                |> (\trained -> Steering.betterHalf trained [ workout Exercises.run, workout Exercises.pullUp ])
                                |> Tuple.second
                                |> List.map .name
                        )
                    |> Expect.equal [ [ "Run" ], [] ]
        , Test.test "leaves out today, a block you hardly began, and a warm-up" <|
            \() ->
                Results.none
                    |> did 0 pullUps Completed
                    |> did 1 pullUps (StoppedEarly { seconds = 119, rounds = 0 })
                    |> did 2 { pullUps | block = Block.unnamed WarmUp pullUps.block.prescription } Completed
                    |> lastDays History.none
                    |> Steering.trainedBefore
                    |> Expect.equal Nothing
        ]


better : Results -> List String
better results =
    betterHalfAfter results ([ Exercises.pullUp, Exercises.airSquat, Exercises.run ] |> List.map workout)
        |> Tuple.first
        |> List.map .name


betterHalfAfter : Results -> List Workout -> ( List Workout, List Workout )
betterHalfAfter =
    lastDays History.none >> Steering.trainedBefore >> Steering.betterHalf


lastDays : History -> Results -> List Day
lastDays history results =
    LastDays.before today
        { collection =
            { equipment = []
            , exercises = Exercises.all
            , blocks = []
            , workouts = List.map workout Exercises.all
            , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
            }
        , results = results
        , history = history
        }


did : Int -> Attempt -> Score -> Results -> Results
did daysAgo attempted score =
    Results.save (Date.add Date.Days -daysAgo today)
        { startedAt = Time.millisToPosix daysAgo
        , workout = workout Exercises.airSquat
        , result = { attempt = attempted, score = score }
        , splits = []
        }


pullUps : Attempt
pullUps =
    attempt Exercises.pullUp


attempt : Exercise -> Attempt
attempt exercise =
    Samples.attempt (Tuple.first (workout exercise).blocks)


workout : Exercise -> Workout
workout exercise =
    Samples.workout exercise.name ( Block.unnamed (Main Metcon) (Samples.amrap 600 [ Set.reps 10 exercise ]), [] )


today : Date
today =
    Date.fromCalendarDate 2026 Time.Jan 10
