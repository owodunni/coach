module Exercises.LibraryTest exposing (suite)

import Exercises.Exercise as Exercise exposing (Substitute(..))
import Exercises.Library as Library
import Expect
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Exercises.Library"
        [ Test.test "every skill and substitute can be looked up" <|
            \() ->
                Library.all
                    |> List.concatMap (\exercise -> List.map .id (Exercise.skills exercise) ++ List.map (\(Substitute _ id) -> id) exercise.substitutes)
                    |> List.filter (\id -> not (List.any (\exercise -> exercise.id == id) Library.all))
                    |> Expect.equal []
        ]
