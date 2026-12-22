module Exercises.LibraryTest exposing (suite)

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
        ]
