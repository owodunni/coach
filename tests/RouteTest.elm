module RouteTest exposing (suite)

import Expect
import Fuzz
import Id
import Introduction.Step as Step
import Route exposing (Route(..))
import Test exposing (Test)
import Url


suite : Test
suite =
    Test.describe "Route"
        [ Test.fuzz
            (Fuzz.oneOfValues [ Today, Workouts, Workout (Id.fromString "fran"), WorkoutExercise { workout = Id.fromString "fran", blockNumber = 1, exercise = Id.fromString "pull-up" }, Blocks, Block (Id.fromString "cindy"), Library, Exercise (Id.fromString "burpee"), Timer, Wiki, Article (Id.fromString "workout-of-the-day"), Clock, Profile, Settings, Equipment, Introduction Step.Exercises ])
            "every screen's address leads back to it"
          <|
            \route ->
                Url.fromString ("http://localhost" ++ Route.toHref route)
                    |> Maybe.map Route.fromUrl
                    |> Expect.equal (Just route)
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
