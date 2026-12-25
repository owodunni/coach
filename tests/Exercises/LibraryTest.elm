module Exercises.LibraryTest exposing (suite)

import Exercises.Exercise as Exercise
import Exercises.Library as Library
import Expect
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Exercises.Library"
        [ Test.test "every skill and substitute can be looked up" <|
            \() ->
                Library.all
                    |> List.concatMap (\exercise -> Exercise.skills exercise ++ Exercise.substitutes exercise)
                    |> List.filter (\exercise -> not (List.member exercise Library.all))
                    |> Expect.equal []
        ]
