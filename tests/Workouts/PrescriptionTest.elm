module Workouts.PrescriptionTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Timer.Format as Format exposing (Format(..))
import Workouts.Prescription as Prescription exposing (Overview(..), Round)
import Workouts.Set as Set exposing (Load(..), Set, Target(..))


suite : Test
suite =
    Test.describe "Workouts.Prescription"
        [ Test.test "writes a rep scheme on one line" <|
            \() ->
                NonEmpty.map (\reps -> [ Set.reps reps Exercises.thruster |> Set.lifting (Kilograms { men = 43, women = 30 }) ]) ( 21, [ 15, 9 ] )
                    |> amounts
                    |> Expect.equal [ [ ( "21-15-9", "Thrusters", "43/30 kg" ) ] ]
        , Test.test "keeps rounds with other exercises apart" <|
            \() ->
                ( [ Set.doing (Seconds 40) Exercises.plank ], [ [ Set.doing (Seconds 40) Exercises.mountainClimber ] ] )
                    |> amounts
                    |> Expect.equal [ [ ( "40s", "Plank", "" ) ], [ ( "40s", "Mountain climbers", "" ) ] ]
        , Test.test "keeps rounds with a climbing load apart" <|
            \() ->
                ( [ fiveDeadliftsAt 60 40 ], [ [ fiveDeadliftsAt 70 50 ] ] )
                    |> amounts
                    |> Expect.equal [ [ ( "5", "Deadlifts", "60/40 kg" ) ], [ ( "5", "Deadlifts", "70/50 kg" ) ] ]
        , Test.test "writes half kilos only where there are any" <|
            \() ->
                ( [ fiveDeadliftsAt 22.5 15 ], [] )
                    |> amounts
                    |> Expect.equal [ [ ( "5", "Deadlifts", "22.5/15 kg" ) ] ]
        , Test.test "keeps rounds apart when only some have a load" <|
            \() ->
                ( [ Set.reps 5 Exercises.deadlift ], [ [ Set.reps 3 Exercises.deadlift |> Set.lifting Heavy ] ] )
                    |> amounts
                    |> Expect.equal [ [ ( "5", "Deadlifts", "" ) ], [ ( "3", "Deadlifts", "heavy" ) ] ]
        , Test.test "joins rounds that are the same, but not across a rest that only some have" <|
            \() ->
                Prescription.overview
                    { format = ForTime { rounds = 6, rests = ( 0, [ 0, 120 ] ), capSeconds = 1800 }
                    , rounds = ( [ Set.reps 25 Exercises.sitUp ], [] )
                    }
                    |> (\overview ->
                            case overview of
                                EveryRound _ ->
                                    []

                                RoundByRound rounds ->
                                    NonEmpty.toList rounds |> List.map (\{ first, last, restSeconds } -> ( first, last, restSeconds ))
                       )
                    |> Expect.equal [ ( 1, 3, 120 ), ( 4, 6, 0 ) ]
        , Test.test "starts over when the format has more rounds than are written down" <|
            \() ->
                [ 2, 6 ]
                    |> List.map (\rounds -> Prescription.startsOver { format = ForTime { rounds = rounds, rests = Format.noRest, capSeconds = 600 }, rounds = NonEmpty.map (\reps -> [ Set.reps reps Exercises.burpee ]) ( 10, [ 5 ] ) })
                    |> Expect.equal [ False, True ]
        , Test.fuzz roundsMuchAlike "loses nothing of any round" <|
            \rounds ->
                List.range 0 (List.length (NonEmpty.toList rounds) - 1)
                    |> List.map (roundIn (overviewOf rounds))
                    |> Expect.equal (NonEmpty.toList rounds |> List.map (List.map written))
        ]


fiveDeadliftsAt : Float -> Float -> Set
fiveDeadliftsAt men women =
    Set.reps 5 Exercises.deadlift |> Set.lifting (Kilograms { men = men, women = women })


amounts : NonEmpty Round -> List (List ( String, String, String ))
amounts rounds =
    (case overviewOf rounds of
        EveryRound rows ->
            [ rows ]

        RoundByRound rounded ->
            NonEmpty.toList rounded |> List.map .rows
    )
        |> List.map (List.map (\row -> ( row.amount, Set.optionsName row.options, Prescription.rowDetail row )))


overviewOf : NonEmpty Round -> Overview
overviewOf rounds =
    Prescription.overview { format = Amrap { seconds = 60 }, rounds = rounds }


type alias Written =
    { amount : String, name : String, load : Maybe Load }


written : Set -> Written
written set =
    { amount = Set.targetName set.target, name = Set.name set, load = set.load }


{-| What an athlete who reads the overview does in a round.
-}
roundIn : Overview -> Int -> List Written
roundIn overview index =
    case overview of
        EveryRound rows ->
            List.map
                (\row ->
                    { amount = String.split "-" row.amount |> List.drop index |> List.head |> Maybe.withDefault row.amount
                    , name = Set.name row
                    , load = row.load
                    }
                )
                rows

        RoundByRound rounds ->
            NonEmpty.toList rounds
                |> List.filter (\{ first, last } -> first <= index + 1 && index + 1 <= last)
                |> List.concatMap .rows
                |> List.map (\row -> { amount = row.amount, name = Set.name row, load = row.load })


{-| Rounds that are all the same but for one thing are the ones an overview can get wrong.
-}
roundsMuchAlike : Fuzzer (NonEmpty Round)
roundsMuchAlike =
    Fuzz.map2
        (\{ rounds } changes ->
            let
                first : Round
                first =
                    Tuple.first rounds
            in
            ( first, List.map (\change -> List.map change first) changes )
        )
        (Fuzzers.prescription Fuzzers.exercise)
        (Fuzz.listOfLengthBetween 0
            4
            (Fuzz.oneOf
                [ Fuzz.map (\count set -> { set | target = Reps count }) (Fuzz.intRange 1 50)
                , Fuzz.constant identity
                , Fuzz.constant (Set.lifting (Kilograms { men = 61, women = 43 }))
                , Fuzz.constant (Set.withNote "fast")
                , Fuzz.constant (Set.withOption Exercises.burpee)
                , Fuzz.constant (\set -> { set | options = ( Exercises.burpee, [] ) })
                ]
            )
        )
