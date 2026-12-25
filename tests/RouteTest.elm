module RouteTest exposing (suite)

import Expect
import Fuzz
import Route exposing (Route(..))
import Test exposing (Test)
import Url


suite : Test
suite =
    Test.describe "Route"
        [ Test.fuzz
            (Fuzz.oneOfValues [ Today, Workouts, Workout "fran", WorkoutExercise { workout = "fran", blockNumber = 1, exercise = "pull-up" }, NewWorkout, EditWorkout "own-1", Blocks, Block "cindy", NewBlock, EditBlock "own-1", Library, Exercise "burpee", NewExercise, EditExercise "own-1", Timer, Wiki, Article "workout-of-the-day", Clock, Settings ])
            "every screen's address leads back to it"
          <|
            \route ->
                Url.fromString ("http://localhost" ++ Route.toHref route)
                    |> Maybe.map Route.fromUrl
                    |> Expect.equal (Just route)
        , Test.fuzz (Fuzz.oneOfValues [ Today, Workouts, Workout "fran" ]) "a screen with its sheet open is still that screen" <|
            \route ->
                [ Route.toHref route, Route.toSheetHref route ]
                    |> List.filterMap (\href -> Url.fromString ("http://localhost" ++ href))
                    |> List.map (\url -> ( Route.fromUrl url, Route.hasSheet url ))
                    |> Expect.equal [ ( route, False ), ( route, True ) ]
        , Test.test "the address the exercises had before leads to the library" <|
            \() ->
                Url.fromString "http://localhost/exercises"
                    |> Maybe.map Route.fromUrl
                    |> Expect.equal (Just Library)
        , Test.test "an unknown address leads to today" <|
            \() ->
                Url.fromString "http://localhost/nowhere"
                    |> Maybe.map Route.fromUrl
                    |> Expect.equal (Just Today)
        ]
