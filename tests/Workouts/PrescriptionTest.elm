module Workouts.PrescriptionTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Prescription as Prescription exposing (Round)
import Workouts.Set as Set exposing (Load(..), Target(..))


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
        , Test.test "keeps the notes" <|
            \() ->
                ( ( Set.reps 5 Exercises.pullUp |> Set.withNote "slow", [] ), [] )
                    |> amounts
                    |> Expect.equal [ [ ( "5", "Pull-ups, slow" ) ] ]
        ]


amounts : NonEmpty Round -> List (List ( String, String ))
amounts rounds =
    Prescription.overview { format = Amrap { seconds = 60 }, rounds = rounds }
        |> NonEmpty.toList
        |> List.map (List.map (\{ amount, name } -> ( amount, name )))
