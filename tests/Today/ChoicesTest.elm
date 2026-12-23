module Today.ChoicesTest exposing (suite)

import Date
import Expect
import Fuzz
import Fuzzers
import Json.Decode as Decode
import Test exposing (Test)
import Today.Choices as Choices
import Today.WorkoutOfTheDay as WorkoutOfTheDay


suite : Test
suite =
    Test.describe "Today.Choices"
        [ Test.fuzz3 (Fuzz.intRange 1 800000) Fuzzers.workouts Fuzzers.workout "a workout that comes later does not change today's" <|
            \day workouts new ->
                let
                    pick : List { a | id : String } -> List String
                    pick =
                        List.map .id
                in
                Choices.forDay (Date.fromRataDie day) workouts
                    |> Choices.among ({ new | id = "new" } :: workouts)
                    |> Expect.all
                        [ pick >> Expect.equal (pick workouts)
                        , WorkoutOfTheDay.fitting Nothing
                            >> Expect.equal (WorkoutOfTheDay.fitting Nothing workouts)
                        ]
        , Test.fuzz2 (Fuzz.intRange 1 800000) Fuzzers.workouts "they are the same after a restart, until the day is over" <|
            \day workouts ->
                Choices.forDay (Date.fromRataDie day) workouts
                    |> Choices.encode
                    |> Decode.decodeValue Choices.decoder
                    |> Expect.all
                        [ Expect.equal (Ok (Choices.forDay (Date.fromRataDie day) workouts))
                        , Result.map (Choices.isFor (Date.fromRataDie day)) >> Expect.equal (Ok True)
                        , Result.map (Choices.isFor (Date.fromRataDie (day + 1))) >> Expect.equal (Ok False)
                        ]
        ]
