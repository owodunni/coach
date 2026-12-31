module Workouts.EarlierResultsTest exposing (suite)

import Date exposing (Date)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Samples
import Test exposing (Test)
import Time
import Workouts.Attempt as Attempt exposing (Attempt, Change(..), Rating(..))
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockId as BlockId
import Workouts.EarlierResults as EarlierResults exposing (Compared(..), EarlierResults, LookBack(..))
import Workouts.Results as Results
import Workouts.Score as Score exposing (Score(..))
import Workouts.Set as Set


suite : Test
suite =
    Test.describe "Workouts.EarlierResults"
        [ Test.fuzz (Fuzz.list done) "your best is Rx when any is, was never stopped, and none of the same rating is better" <|
            \all ->
                let
                    candidates : Rating -> List Score
                    candidates rating =
                        List.filter (\( attempt, score ) -> Attempt.rating attempt == rating && Score.secondsUntilStopped score == Nothing) all
                            |> List.map Tuple.second

                    expected : Maybe ( Compared, Maybe (List Float) )
                    expected =
                        [ ( AsPrescribed, Rx ), ( WithOtherChanges, Scaled ) ]
                            |> List.filterMap (\( compared, rating ) -> candidates rating |> List.filterMap Score.rank |> List.maximum |> Maybe.map (\rank -> ( compared, Just rank )))
                            |> List.head
                in
                lookBackAt prescribed all |> Expect.equal expected
        , Test.fuzz (Fuzz.list done) "the results of a block are all there, the newest first" <|
            \all ->
                EarlierResults.ofBlock metcon.id (saved all)
                    |> List.map (\{ result } -> ( result.attempt, result.score ))
                    |> Expect.equal (List.reverse all)
        , Test.test "with the same changes as before, your best is of those" <|
            \() ->
                [ ( prescribed, rounds 9 ), ( onYourKnees, rounds 12 ), ( withBand, rounds 15 ) ]
                    |> lookBackAt onYourKnees
                    |> Expect.equal (Just ( WithTheseChanges, Score.rank (rounds 12) ))
        , Test.test "a substitute in a composed workout is no result of the block as prescribed, but the same work as that change" <|
            \() ->
                Expect.all
                    [ \_ -> [ ( composed, rounds 20 ) ] |> lookBackAt prescribed |> Expect.equal Nothing
                    , \_ -> [ ( composed, rounds 20 ) ] |> lookBackAt withSubstitute |> Expect.equal (Just ( WithTheseChanges, Score.rank (rounds 20) ))
                    , \_ -> [ ( prescribed, rounds 20 ), ( withSubstitute, rounds 9 ) ] |> lookBackAt composed |> Expect.equal (Just ( AsPrescribed, Score.rank (rounds 9) ))
                    ]
                    ()
        , Test.test "a block that was prescribed differently then is not compared" <|
            \() ->
                [ ( Samples.attempt { metcon | prescription = Samples.amrap 1200 [ Set.reps 5 Exercises.pullUp, Set.reps 10 Exercises.pushUp ] }, rounds 20 ) ]
                    |> lookBackAt prescribed
                    |> Expect.equal Nothing
        , Test.test "a block that you only complete says when you last did it, and not when you stopped it" <|
            \() ->
                [ ( prescribed, Completed ), ( prescribed, StoppedEarly { seconds = 200, rounds = 1 } ) ]
                    |> saved
                    |> EarlierResults.lookBack prescribed
                    |> Expect.equal (Just (LastDone (day 0)))
        , Test.test "finishing beats the cap" <|
            \() ->
                [ ( prescribed, StoppedByCap { rounds = 4, extraReps = 3 } ), ( prescribed, Time 700 ), ( prescribed, StoppedByCap { rounds = 4, extraReps = 9 } ) ]
                    |> lookBackAt prescribed
                    |> Expect.equal (Just ( AsPrescribed, Score.rank (Time 700) ))
        ]


lookBackAt : Attempt -> List ( Attempt, Score ) -> Maybe ( Compared, Maybe (List Float) )
lookBackAt attempt all =
    case EarlierResults.lookBack attempt (saved all) of
        Just (Best ( compared, { result } )) ->
            Just ( compared, Score.rank result.score )

        Just (LastDone _) ->
            Nothing

        Nothing ->
            Nothing


{-| One a day.
-}
saved : List ( Attempt, Score ) -> EarlierResults
saved =
    List.indexedMap Tuple.pair
        >> List.foldl
            (\( number, ( attempt, score ) ) ->
                Results.save (day number)
                    { startedAt = Time.millisToPosix number
                    , workout = Samples.workout "Any" ( attempt.block, [] )
                    , result = { attempt = attempt, score = score }
                    , splits = []
                    }
            )
            Results.none
        >> EarlierResults.from Exercises.all


day : Int -> Date
day number =
    Date.fromRataDie (700000 + number)


done : Fuzzer ( Attempt, Score )
done =
    Fuzz.pair (Fuzz.oneOfValues [ prescribed, onYourKnees, withBand ])
        (Fuzz.oneOf
            [ Fuzz.map2 (\count reps -> RoundsAndReps { rounds = count, extraReps = reps }) (Fuzz.intRange 0 20) (Fuzz.intRange 0 14)
            , Fuzz.map2 (\count seconds -> StoppedEarly { seconds = seconds, rounds = count }) (Fuzz.intRange 0 20) (Fuzz.intRange 120 1200)
            ]
        )


rounds : Int -> Score
rounds count =
    RoundsAndReps { rounds = count, extraReps = 0 }


metcon : Block
metcon =
    Samples.block "Pull and push" (Main Metcon) (Samples.amrap 600 [ Set.reps 5 Exercises.pullUp, Set.reps 10 Exercises.pushUp ])


prescribed : Attempt
prescribed =
    Samples.attempt metcon


onYourKnees : Attempt
onYourKnees =
    { prescribed | changes = [ ( Exercises.pushUp, Scale "on your knees" ) ] }


withBand : Attempt
withBand =
    { prescribed | changes = [ ( Exercises.pullUp, Scale "with a band" ) ] }


withSubstitute : Attempt
withSubstitute =
    { prescribed | changes = [ ( Exercises.pullUp, SubstituteWith 1 Exercises.burpee ) ] }


composed : Attempt
composed =
    Samples.attempt
        { metcon
            | id = BlockId.withSubstitutes [ { exercise = Exercises.pullUp.id, substitute = Exercises.burpee.id } ] metcon.id
            , prescription = Samples.amrap 600 [ Set.reps 5 Exercises.burpee, Set.reps 10 Exercises.pushUp ]
        }
