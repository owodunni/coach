module Workouts.ResultsTest exposing (suite)

import Date exposing (Date)
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Json.Decode as Decode
import Json.Encode as Encode
import NonEmpty
import Test exposing (Test)
import Time
import Timer.Format as Format exposing (Format(..))
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Kind(..), MainKind(..))
import Workouts.Prescription as Prescription
import Workouts.Results as Results exposing (DoneBlock, Results)
import Workouts.Score exposing (Score(..))
import Workouts.Set as Set exposing (Set, Target(..))


suite : Test
suite =
    Test.describe "Workouts.Results"
        [ Test.fuzz results "are the same after a restart, also those this version cannot read" <|
            \saved ->
                let
                    file : String
                    file =
                        Results.encode saved
                            |> Decode.decodeValue (Decode.list Decode.value)
                            |> Result.withDefault []
                            |> (::) fromLater
                            |> Encode.list identity
                            |> Encode.encode 0
                in
                Decode.decodeString Results.decoder file
                    |> Result.map (Results.encode >> Encode.encode 0)
                    |> Expect.equal (Ok file)
        , Test.fuzz3 results doneBlock doneBlock "saving more of a block replaces it, keeps its date and leaves the others" <|
            \saved first more ->
                let
                    before : List ( Int, String )
                    before =
                        startsAndDates (Results.save today first saved)
                in
                Results.save today first saved
                    |> Results.save tomorrow { more | startedAt = first.startedAt }
                    |> startsAndDates
                    |> Expect.equal before
        , Test.fuzz readable "can be read again, but not those of another day" <|
            \done ->
                Results.save today done Results.none
                    |> Results.encode
                    |> Decode.decodeValue Results.decoder
                    |> Result.map (\saved -> [ today, tomorrow ] |> List.map (\date -> Results.on date Exercises.all saved))
                    |> Expect.equal (Ok [ [ done.result ], [] ])
        , Test.test "can be read from before a block had a style" <|
            \() ->
                Results.save today everything Results.none
                    |> Results.encode
                    |> Encode.encode 0
                    |> String.replace "\"style\":\"crossFit\"," ""
                    |> Decode.decodeString Results.decoder
                    |> Result.map (Results.on today Exercises.all)
                    |> Expect.equal (Ok [ everything.result ])
        , Test.test "can be read when an exercise is gone, which then has only its name" <|
            \() ->
                Results.save today everything Results.none
                    |> Results.on today (List.filter ((/=) Exercises.singleUnder) Exercises.all)
                    |> List.concatMap (.attempt >> Attempt.prescriptionToDo >> Prescription.allSets)
                    |> List.concatMap (.options >> NonEmpty.toList)
                    |> List.map (\{ name, zones } -> ( name, zones /= Nothing ))
                    |> Expect.equal [ ( "Single-unders", False ), ( "Pull-ups", True ), ( "Run", True ) ]
        , Test.test "have all that is needed to read them later: phones have files like this" <|
            \() ->
                Results.none
                    |> Results.save today everything
                    |> Results.encode
                    |> Encode.encode 0
                    |> Expect.equal
                        ("""[{"startedAt":1000,"date":"2026-01-02","workout":{"id":"heavy","name":"Heavy"},"""
                            ++ """"block":{"id":"","name":"Metcon","kind":"metcon","style":"crossFit","company":"solo","prescription":{"format":{"type":"amrap","seconds":600},"""
                            ++ """"rounds":[[{"target":{"type":"reps","count":10},"load":null,"exercise":"double-under","note":null},"""
                            ++ """{"target":{"type":"reps","count":5},"load":null,"exercise":"pull-up","note":null},"""
                            ++ """{"target":{"type":"reps","count":3},"load":null,"exercise":"burpee","note":null,"otherOptions":["run"]}]]},"pairings":[],"video":null,"sources":[]},"""
                            ++ """"exerciseNames":{"burpee":"Burpees","double-under":"Double-unders","pull-up":"Pull-ups","run":"Run","single-under":"Single-unders"},"""
                            ++ """"picks":[{"options":["burpee","run"],"picked":"run"}],"""
                            ++ """"changes":[{"exercise":"double-under","type":"substitute","substitute":"single-under","timesAsMuch":2},{"exercise":"pull-up","type":"scaling","how":"with a band"}],"""
                            ++ """"score":{"type":"stoppedEarly","seconds":125,"rounds":2},"splits":[60,62]}]"""
                        )
        ]


everything : DoneBlock
everything =
    { startedAt = Time.millisToPosix 1000
    , workout = { id = "heavy", name = "Heavy", blocks = ( Block.unnamed (Main Metcon) prescription, [] ), video = Nothing, sources = [], remix = Nothing }
    , result =
        { attempt =
            { block = Block.unnamed (Main Metcon) prescription
            , picks = [ ( ( Exercises.burpee, [ Exercises.run ] ), Exercises.run ) ]
            , changes = [ ( Exercises.doubleUnder, SubstituteWith 2 Exercises.singleUnder ), ( Exercises.pullUp, Scale "with a band" ) ]
            }
        , score = StoppedEarly { seconds = 125, rounds = 2 }
        }
    , splits = [ 60, 62 ]
    }


prescription : { format : Format, rounds : ( List Set, List (List Set) ) }
prescription =
    { format = Amrap { seconds = 600 }
    , rounds =
        ( [ Set.reps 10 Exercises.doubleUnder, Set.reps 5 Exercises.pullUp, Set.reps 3 Exercises.burpee |> Set.withOption Exercises.run ]
        , []
        )
    }


fromLater : Encode.Value
fromLater =
    Encode.object
        [ ( "startedAt", Encode.string "not a number any more" )
        , ( "score", Encode.object [ ( "type", Encode.string "not known yet" ) ] )
        ]


startsAndDates : Results -> List ( Int, String )
startsAndDates =
    Results.encode
        >> Decode.decodeValue (Decode.list (Decode.map2 Tuple.pair (Decode.field "startedAt" Decode.int) (Decode.field "date" Decode.string)))
        >> Result.withDefault []
        >> List.sort


today : Date
today =
    Date.fromCalendarDate 2026 Time.Jan 2


tomorrow : Date
tomorrow =
    Date.add Date.Days 1 today


readable : Fuzzer DoneBlock
readable =
    Fuzz.map4
        (\block change picks score -> { everything | result = { attempt = { block = block, picks = picks, changes = [ change ] }, score = score } })
        (Fuzzers.block anExercise |> Fuzz.filter (.prescription >> .format >> Format.equipment >> List.isEmpty))
        (Fuzz.map2 Tuple.pair anExercise (Fuzz.oneOf [ Fuzz.map (SubstituteWith 0.5) anExercise, Fuzz.constant (Scale "lighter"), Fuzz.constant (ScaleTo ( Reps 45, [ Seconds 30 ] )) ]))
        (Fuzz.listOfLengthBetween 0 2 (Fuzz.map2 (\picked other -> ( ( other, [ picked ] ), picked )) anExercise anExercise))
        someScore


anExercise : Fuzzer Exercise
anExercise =
    Fuzz.oneOfValues Exercises.all


results : Fuzzer Results
results =
    Fuzz.list doneBlock |> Fuzz.map (List.foldl (Results.save today) Results.none)


doneBlock : Fuzzer DoneBlock
doneBlock =
    Fuzz.map5 (\startedAt workout attempt score splits -> { startedAt = Time.millisToPosix startedAt, workout = workout, result = { attempt = attempt, score = score }, splits = splits })
        (Fuzz.intRange 0 9)
        Fuzzers.workout
        Fuzzers.attempt
        someScore
        (Fuzz.listOfLengthBetween 0 3 (Fuzz.intRange 1 300))


someScore : Fuzzer Score
someScore =
    Fuzz.oneOfValues [ Time 522, StoppedByCap { rounds = 2, extraReps = 5 }, StoppedEarly { seconds = 40, rounds = 0 }, RoundsAndReps { rounds = 7, extraReps = 14 }, HeaviestLoad 102.5, Completed ]
