module Workouts.PrescriptionTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Prescription as Prescription exposing (Overview(..), Round)
import Workouts.Set as Set exposing (Load(..), Set, Target(..))


suite : Test
suite =
    Test.describe "Workouts.Prescription"
        [ Test.test "writes a rep scheme on one line" <|
            \() ->
                NonEmpty.map (\reps -> ( Set.reps reps Exercises.thruster |> Set.lifting (Kilograms { men = 43, women = 30 }), [] )) ( 21, [ 15, 9 ] )
                    |> amounts
                    |> Expect.equal [ [ ( "21-15-9 at 43/30 kg", "Thrusters" ) ] ]
        , Test.test "keeps rounds with other exercises apart" <|
            \() ->
                ( ( Set.doing (Seconds 40) Exercises.plank, [] ), [ ( Set.doing (Seconds 40) Exercises.mountainClimber, [] ) ] )
                    |> amounts
                    |> Expect.equal [ [ ( "40 s", "Plank" ) ], [ ( "40 s", "Mountain climbers" ) ] ]
        , Test.test "writes a climbing load once" <|
            \() ->
                ( ( fiveDeadliftsAt 60 40, [] ), [ ( fiveDeadliftsAt 70 50, [] ) ] )
                    |> amounts
                    |> Expect.equal [ [ ( "5 at 60/40-70/50 kg", "Deadlifts" ) ] ]
        , Test.test "keeps rounds apart when only some have a load" <|
            \() ->
                ( ( Set.reps 5 Exercises.deadlift, [] ), [ ( Set.reps 3 Exercises.deadlift |> Set.lifting Heavy, [] ) ] )
                    |> amounts
                    |> Expect.equal [ [ ( "5", "Deadlifts" ) ], [ ( "3 heavy", "Deadlifts" ) ] ]
        , Test.test "starts over when the format has more rounds than are written down" <|
            \() ->
                [ 2, 6 ]
                    |> List.map (\rounds -> Prescription.startsOver { format = ForTime { rounds = rounds, capSeconds = 600 }, rounds = NonEmpty.map (\reps -> ( Set.reps reps Exercises.burpee, [] )) ( 10, [ 5 ] ) })
                    |> Expect.equal [ False, True ]
        , Test.test "keeps the notes" <|
            \() ->
                ( ( Set.reps 5 Exercises.pullUp |> Set.withNote "slow", [] ), [] )
                    |> amounts
                    |> Expect.equal [ [ ( "5", "Pull-ups, slow" ) ] ]
        ]


fiveDeadliftsAt : Int -> Int -> Set
fiveDeadliftsAt men women =
    Set.reps 5 Exercises.deadlift |> Set.lifting (Kilograms { men = men, women = women })


amounts : NonEmpty Round -> List (List ( String, String ))
amounts rounds =
    Prescription.overview { format = Amrap { seconds = 60 }, rounds = rounds }
        |> (\overview ->
                case overview of
                    EveryRound rows ->
                        [ rows ]

                    RoundByRound rounded ->
                        NonEmpty.toList rounded
           )
        |> List.map (List.map (\{ amount, name } -> ( amount, name )))
