module Today.WorkoutOfTheDayTest exposing (suite)

import Date exposing (Date)
import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Id
import Samples
import Test exposing (Test)
import Time
import Today.History as History exposing (History)
import Today.LastDays as LastDays exposing (Day)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Results as Results exposing (Results)
import Workouts.Score exposing (Score(..))
import Workouts.Set as Set
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.WorkoutOfTheDay"
        [ Test.fuzz3 Fuzzers.workouts Fuzzers.favourites days "asking for another goes through every workout before repeating one" <|
            \workouts favourites date ->
                let
                    ordered : List Workout
                    ordered =
                        WorkoutOfTheDay.inOrder date [] favourites workouts
                in
                List.range 0 (List.length workouts - 1)
                    |> List.filterMap (\skipped -> WorkoutOfTheDay.choose { skipped = skipped } ordered)
                    |> idsOf
                    |> List.sort
                    |> Expect.equal (List.sort (idsOf workouts))
        , Test.test "one from the library comes twice as often as a composed one, and a favourite makes that six times as often" <|
            \() ->
                let
                    daysWith : String -> Favourites -> Float
                    daysWith id favourites =
                        List.range 738001 741000
                            |> List.filterMap
                                (\day ->
                                    [ workout "run" (block "run" Exercises.run), workout "_snatch" (block "snatch" Exercises.dumbbellSnatch) ]
                                        |> WorkoutOfTheDay.inOrder (Date.fromRataDie day) [] favourites
                                        |> List.head
                                )
                            |> List.filter (.id >> Id.toString >> (==) id)
                            |> List.length
                            |> toFloat
                in
                Expect.all
                    [ \() -> daysWith "run" Favourites.none |> Expect.within (Expect.Absolute 100) 2000
                    , \() -> daysWith "_snatch" (Favourites.fromIds [ Equipment.dumbbells.id ]) |> Expect.within (Expect.Absolute 100) 2250
                    ]
                    ()
        , Test.fuzz (Fuzz.intRange 1 7) "a main block of the last seven days comes last, done or only shown, also with a substitute" <|
            \daysAgo ->
                let
                    other : Workout
                    other =
                        workout "other" (block "other" Exercises.pullUp)

                    first : History -> Results -> Maybe String
                    first history results =
                        inOrderAfter history results [ version, other ] |> List.head
                in
                [ first (History.recommend (ago daysAgo) seen History.none) Results.none
                , first History.none (did daysAgo seen Results.none)
                ]
                    |> Expect.equal [ Just "other", Just "other" ]
        , Test.test "when all of them are from the last seven days, the longest ago comes first" <|
            \() ->
                let
                    workouts : List Workout
                    workouts =
                        [ Exercises.run, Exercises.pullUp, Exercises.airSquat ] |> List.map (\exercise -> workout exercise.name (block exercise.name exercise))
                in
                inOrderAfter History.none (List.map2 did [ 2, 5, 1 ] workouts |> List.foldl (<|) Results.none) workouts
                    |> Expect.equal [ "Pull-ups", "Run", "Air squats" ]
        , Test.fuzz (Fuzz.intRange 2 7) "one that trains what yesterday's did comes after another of the last seven days" <|
            \daysAgo ->
                let
                    pullUps : String -> Workout
                    pullUps name =
                        workout name (block name Exercises.pullUp)

                    runs : Workout
                    runs =
                        workout "runs" (block "runs" Exercises.run)
                in
                inOrderAfter History.none (Results.none |> did daysAgo runs |> did 1 (pullUps "yesterday")) [ pullUps "new", runs ]
                    |> Expect.equal [ "runs", "new" ]
        , Test.test "a workout that you stopped at once and still ended counts as yesterday's" <|
            \() ->
                let
                    stopped : Results
                    stopped =
                        Results.save (ago 1)
                            { startedAt = Time.millisToPosix 1
                            , workout = seen
                            , result = { attempt = Samples.attempt (Tuple.first seen.blocks), score = StoppedEarly { seconds = 60, rounds = 0 } }
                            , splits = []
                            }
                            Results.none
                in
                inOrderAfter (History.finish (ago 1) seen History.none) stopped [ version, workout "other" (block "other" Exercises.run) ]
                    |> Expect.equal [ "other", "version" ]
        , Test.test "a remix that Today showed yesterday still counts when it is gone" <|
            \() ->
                inOrderAfter (History.recommend (ago 1) (workout "gone" (block "cindy" Exercises.pullUp)) History.none) Results.none [ version, workout "other" (block "other" Exercises.run) ]
                    |> Expect.equal [ "other", "version" ]
        , Test.fuzz2 (Fuzz.intRange 1 6) days "no remix comes right after another of the same workout, when others can go between" <|
            \count date ->
                let
                    named : String -> (Int -> String) -> List Workout
                    named name toBlock =
                        List.range 1 count |> List.map (\number -> workout (name ++ String.fromInt number) (block (toBlock number) Exercises.pullUp))
                in
                WorkoutOfTheDay.inOrder date [] Favourites.none (named "remix" (always "cindy") ++ named "other" String.fromInt)
                    |> List.take count
                    |> List.map (.name >> String.startsWith "remix")
                    |> (\areRemixes -> List.map2 (&&) areRemixes (List.drop 1 areRemixes))
                    |> List.member True
                    |> Expect.equal False
        ]


inOrderAfter : History -> Results -> List Workout -> List String
inOrderAfter history results workouts =
    let
        lastDays : List Day
        lastDays =
            LastDays.before today
                { collection =
                    { equipment = []
                    , exercises = Exercises.all
                    , blocks = []
                    , workouts = [ seen ]
                    , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
                    }
                , results = results
                , history = history
                }
    in
    WorkoutOfTheDay.inOrder today lastDays Favourites.none workouts |> List.map .name


did : Int -> Workout -> Results -> Results
did daysAgo done =
    Results.save (ago daysAgo)
        { startedAt = Time.millisToPosix daysAgo
        , workout = done
        , result = { attempt = Samples.attempt (Tuple.first done.blocks), score = Completed }
        , splits = []
        }


seen : Workout
seen =
    workout "seen" (block "cindy~pull-up--ring-row" Exercises.pullUp)


version : Workout
version =
    workout "version" (block "cindy" Exercises.pullUp)


workout : String -> Block -> Workout
workout name main =
    Samples.workout name ( main, [] )


block : String -> Exercise -> Block
block name exercise =
    Samples.block name (Main Metcon) (Samples.amrap 600 [ Set.reps 10 exercise ])


days : Fuzzer Date
days =
    Fuzz.intRange 700000 800000 |> Fuzz.map Date.fromRataDie


today : Date
today =
    Date.fromCalendarDate 2026 Time.Jan 10


ago : Int -> Date
ago daysAgo =
    Date.add Date.Days -daysAgo today


idsOf : List Workout -> List String
idsOf =
    List.map (.id >> Id.toString)
