module Workouts.BlockTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Test exposing (Test)
import Workouts.Block as Block
import Workouts.Set as Set


suite : Test
suite =
    Test.describe "Workouts.Block"
        [ Test.test "names the equipment of options together" <|
            \() ->
                [ Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.kettlebellSwing, Set.reps 5 Exercises.thruster ]
                    |> Block.equipmentNames
                    |> Expect.equal [ "Barbell", "Pull-up bar or Kettlebell" ]
        , Test.test "asks nothing for options when you can do one with what you need anyway" <|
            \() ->
                Expect.all
                    [ \() -> [ Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.burpee ] |> Block.equipmentNames |> Expect.equal []
                    , \() -> [ Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.thruster, Set.reps 5 Exercises.deadlift ] |> Block.equipmentNames |> Expect.equal [ "Barbell" ]
                    ]
                    ()
        , Test.test "names equipment once when every option needs the same" <|
            \() ->
                [ Set.reps 5 Exercises.thruster |> Set.withOption Exercises.deadlift ]
                    |> Block.equipmentNames
                    |> Expect.equal [ "Barbell" ]
        ]
