module Today.ChoicesTest exposing (suite)

import Date
import Expect
import Fuzz
import Fuzzers
import Id
import Json.Decode as Decode
import Library.Collection exposing (Collection)
import Test exposing (Test)
import Today.Choices as Choices
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.Choices"
        [ Test.fuzz3 (Fuzz.intRange 1 800000) Fuzzers.workouts Fuzzers.workout "a workout that comes later does not change today's" <|
            \day workouts new ->
                Choices.forDay (Date.fromRataDie day) (libraryWith workouts)
                    |> Choices.among (libraryWith ({ new | id = Id.fromString "new" } :: workouts))
                    |> Expect.equal (libraryWith workouts)
        , Test.fuzz3 (Fuzz.intRange 1 800000) Fuzzers.workouts (Fuzz.oneOfValues [ identity, Choices.showChanged { workout = Id.fromString "own-1" } ]) "they are the same after a restart, until the day is over" <|
            \day workouts change ->
                Choices.forDay (Date.fromRataDie day) (libraryWith workouts)
                    |> change
                    |> Choices.encode
                    |> Decode.decodeValue Choices.decoder
                    |> Expect.all
                        [ Expect.equal (Ok (Choices.forDay (Date.fromRataDie day) (libraryWith workouts) |> change))
                        , Result.map (Choices.isFor (Date.fromRataDie day)) >> Expect.equal (Ok True)
                        , Result.map (Choices.isFor (Date.fromRataDie (day + 1))) >> Expect.equal (Ok False)
                        ]
        ]


libraryWith : List Workout -> Collection
libraryWith workouts =
    { equipment = []
    , exercises = []
    , blocks = List.map (\{ id, blocks } -> blocks |> Tuple.first |> (\block -> { block | id = Id.fromString (Id.toString id) })) workouts
    , workouts = workouts
    , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
    }
