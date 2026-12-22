module Workouts.LibraryTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Test exposing (Test)
import Workouts.Library as Library


suite : Test
suite =
    Test.describe "Workouts.Library"
        [ Test.test "finds every workout by its own id" <|
            \() ->
                Library.all
                    |> List.filterMap (.id >> Library.find)
                    |> Expect.equal Library.all
        , Test.test "every workout has something to do, that can be looked up" <|
            \() ->
                Library.all
                    |> List.filter
                        (\{ movements } ->
                            List.isEmpty movements
                                || List.any (\{ exercise } -> Exercises.find exercise.id /= Just exercise) movements
                        )
                    |> Expect.equal []
        ]
