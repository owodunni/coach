module Today.ChoicesTest exposing (suite)

import Date
import Expect
import Fuzz
import Fuzzers
import Json.Decode as Decode
import NonEmpty
import Test exposing (Test)
import Today.Choices as Choices
import Workouts.Block exposing (Block)
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.Choices"
        [ Test.fuzz3 (Fuzz.intRange 1 800000) Fuzzers.workouts Fuzzers.workout "a workout that comes later does not change today's" <|
            \day workouts new ->
                let
                    library : { workouts : List Workout, blocks : List Block }
                    library =
                        libraryWith workouts
                in
                Choices.forDay (Date.fromRataDie day) library
                    |> Choices.among { workouts = { new | id = "new" } :: workouts, blocks = NonEmpty.toList (NonEmpty.map (\block -> { block | id = "new" }) new.blocks) ++ library.blocks }
                    |> Expect.equal library
        , Test.fuzz2 (Fuzz.intRange 1 800000) Fuzzers.workouts "they are the same after a restart, until the day is over" <|
            \day workouts ->
                Choices.forDay (Date.fromRataDie day) (libraryWith workouts)
                    |> Choices.encode
                    |> Decode.decodeValue Choices.decoder
                    |> Expect.all
                        [ Expect.equal (Ok (Choices.forDay (Date.fromRataDie day) (libraryWith workouts)))
                        , Result.map (Choices.isFor (Date.fromRataDie day)) >> Expect.equal (Ok True)
                        , Result.map (Choices.isFor (Date.fromRataDie (day + 1))) >> Expect.equal (Ok False)
                        ]
        ]


libraryWith : List Workout -> { workouts : List Workout, blocks : List Block }
libraryWith workouts =
    { workouts = workouts, blocks = workouts |> List.concatMap (.blocks >> NonEmpty.toList) |> List.indexedMap (\index block -> { block | id = String.fromInt index }) }
