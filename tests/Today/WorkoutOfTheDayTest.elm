module Today.WorkoutOfTheDayTest exposing (suite)

import Date
import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import Workouts.Filter as Filter


suite : Test
suite =
    Test.describe "Today.WorkoutOfTheDay"
        [ Test.fuzz2 (Fuzz.maybe Fuzzers.filter) Fuzzers.workouts "goes by what a filter starts out with until you set one" <|
            \filter workouts ->
                WorkoutOfTheDay.fitting filter workouts
                    |> Expect.equal (List.filter (Filter.matches (Maybe.withDefault Filter.init filter)) workouts)
        , Test.fuzz3 Fuzzers.workouts Fuzzers.workouts (Fuzz.intRange 700000 800000) "skipping goes through every workout before repeating one, the better half first" <|
            \better others today ->
                List.range 0 (List.length better + List.length others - 1)
                    |> List.filterMap (\skipped -> WorkoutOfTheDay.choose (Date.fromRataDie today) { skipped = skipped } ( better, others ))
                    |> List.map .id
                    |> (\names -> ( List.sort (List.take (List.length better) names), List.sort (List.drop (List.length better) names) ))
                    |> Expect.equal ( List.sort (List.map .id better), List.sort (List.map .id others) )
        , Test.fuzz3 Fuzzers.workout Fuzzers.workouts (Fuzz.intRange 700000 800000) "tomorrow has the next workout, when nothing steers it" <|
            \first others today ->
                WorkoutOfTheDay.choose (Date.fromRataDie (today + 1)) { skipped = 0 } ( first :: others, [] )
                    |> Expect.equal (WorkoutOfTheDay.choose (Date.fromRataDie today) { skipped = 1 } ( first :: others, [] ))
        ]
