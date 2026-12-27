module Workouts.BlockTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Block as Block
import Workouts.Set as Set


suite : Test
suite =
    Test.describe "Workouts.Block"
        [ Test.test "names what you need for one of the options, and nothing when you need no more for it" <|
            \() ->
                [ [ Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.kettlebellSwing, Set.reps 5 Exercises.thruster ]
                , [ Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.burpee ]
                , [ Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.thruster, Set.reps 5 Exercises.deadlift ]
                , [ Set.reps 5 Exercises.thruster |> Set.withOption Exercises.deadlift ]
                ]
                    |> List.map (\sets -> Block.equipmentNames [ { format = Amrap { seconds = 60 }, rounds = ( sets, [] ) } ])
                    |> Expect.equal [ [ "Barbell", "Pull-up bar or Kettlebell" ], [], [ "Barbell" ], [ "Barbell" ] ]
        ]
