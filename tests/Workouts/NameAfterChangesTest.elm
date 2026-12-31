module Workouts.NameAfterChangesTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Id
import Test exposing (Test)
import Workouts.NameAfterChanges as NameAfterChanges


suite : Test
suite =
    Test.describe "Workouts.NameAfterChanges"
        [ Test.test "a substitute takes the place of its exercise in a list, and of nothing else" <|
            \() ->
                [ ( "Sit-ups, then handstand push-ups", [ ( handstandPushUp, Exercises.pushUp ) ] )
                , ( "Sit-ups, then handstand push-ups", [ ( handstandPushUp, Exercises.sitUp ), ( Exercises.sitUp, Exercises.burpee ) ] )
                , ( "Fran and Sit-ups, then handstand push-ups", [ ( Exercises.sitUp, Exercises.plank ) ] )
                , ( "Handstand push-ups", [ ( Exercises.pushUp, Exercises.burpee ) ] )
                , ( "Climbing burpees", [ ( Exercises.burpee, Exercises.sitUp ) ] )
                , ( "Sit up and run, twice", [ ( Exercises.run, Exercises.burpee ) ] )
                ]
                    |> List.map
                        (\( name, replaced ) ->
                            NameAfterChanges.replaceIn name (List.map (\( exercise, substitute ) -> { exercise = exercise, substitute = substitute }) replaced)
                                |> (\after -> ( after.name, List.map (.substitute >> .name) after.others ))
                        )
                    |> Expect.equal
                        [ ( "Sit-ups, then push-ups", [] )
                        , ( "Burpees, then sit-ups", [] )
                        , ( "Fran and plank, then handstand push-ups", [] )
                        , ( "Handstand push-ups", [ "Burpees" ] )
                        , ( "Climbing burpees", [ "Sit-ups" ] )
                        , ( "Sit up and run, twice", [ "Burpees" ] )
                        ]
        ]


handstandPushUp : Exercise
handstandPushUp =
    let
        pushUp : Exercise
        pushUp =
            Exercises.pushUp
    in
    { pushUp | id = Id.fromString "handstand-push-up", name = "Handstand push-ups" }
