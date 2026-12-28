module Today.WorkoutOfTheDayTest exposing (suite)

import Date
import Expect
import Fuzz
import Fuzzers
import Id
import Test exposing (Test)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.WorkoutOfTheDay"
        [ Test.fuzz3 Fuzzers.workouts Fuzzers.workouts (Fuzz.intRange 700000 800000) "skipping goes through every workout before repeating one, the better half first" <|
            \better others today ->
                List.range 0 (List.length better + List.length others - 1)
                    |> List.filterMap (\skipped -> WorkoutOfTheDay.choose { skipped = skipped } (WorkoutOfTheDay.inTurn (Date.fromRataDie today) ( better, others )))
                    |> List.map (.id >> Id.toString)
                    |> (\ids -> ( List.sort (List.take (List.length better) ids), List.sort (List.drop (List.length better) ids) ))
                    |> Expect.equal ( List.sort (List.map (.id >> Id.toString) better), List.sort (List.map (.id >> Id.toString) others) )
        , Test.fuzz3 Fuzzers.workout Fuzzers.workouts (Fuzz.intRange 700000 800000) "tomorrow has the next workout, when nothing steers it" <|
            \first others today ->
                WorkoutOfTheDay.choose { skipped = 0 } (WorkoutOfTheDay.inTurn (Date.fromRataDie (today + 1)) ( first :: others, [] ))
                    |> Expect.equal (WorkoutOfTheDay.choose { skipped = 1 } (WorkoutOfTheDay.inTurn (Date.fromRataDie today) ( first :: others, [] )))
        , Test.fuzz2 Fuzzers.workouts (Fuzz.intRange 1 6) "every remix gets its day, and none comes right after another of the same workout when others can go between" <|
            \workouts count ->
                let
                    others : List Workout
                    others =
                        List.indexedMap (\index workout -> { workout | id = Id.fromString ("other-" ++ String.fromInt index) }) (workouts ++ workouts)

                    remixes : List Workout
                    remixes =
                        List.head workouts
                            |> Maybe.map (\workout -> List.range 1 count |> List.map (\number -> { workout | id = Id.fromString ("own-" ++ String.fromInt number), remix = Just { original = { id = Id.fromString "cindy", name = "Cindy", blocks = [] }, changes = [] } }))
                            |> Maybe.withDefault []

                    days : List Workout
                    days =
                        WorkoutOfTheDay.spread (remixes ++ others)
                in
                Expect.all
                    [ List.map (.id >> Id.toString) >> List.sort >> Expect.equal (List.sort (List.map (.id >> Id.toString) (remixes ++ others)))
                    , \_ ->
                        if List.length others < List.length remixes then
                            Expect.pass

                        else
                            List.map2 (\one next -> one.remix /= Nothing && next.remix /= Nothing) days (List.drop 1 days)
                                |> List.member True
                                |> Expect.equal False
                    ]
                    days
        ]
