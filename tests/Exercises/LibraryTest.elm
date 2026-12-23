module Exercises.LibraryTest exposing (suite)

import Exercises.Exercise as Exercise
import Exercises.Library as Library
import Expect
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Exercises.Library"
        [ Test.test "finds every exercise by its own id" <|
            \() ->
                Library.all
                    |> List.filterMap (.id >> Library.find)
                    |> Expect.equal Library.all
        , Test.test "every skill and substitute can be looked up" <|
            \() ->
                Library.all
                    |> List.concatMap (\exercise -> Exercise.skills exercise ++ Exercise.substitutes exercise)
                    |> List.filter (\exercise -> Library.find exercise.id /= Just exercise)
                    |> Expect.equal []
        , Test.test "a substitute does without some of the equipment" <|
            \() ->
                Library.all
                    |> List.filter
                        (\exercise ->
                            Exercise.substitutes exercise
                                |> List.any (\substitute -> List.all (\item -> List.member item substitute.equipment) exercise.equipment)
                        )
                    |> Expect.equal []
        ]
