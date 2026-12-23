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
            (Fuzz.oneOfValues [ Today, Workouts, Workout "fran", Import, Exercises, Exercise "burpee", Timer, Wiki, Article "workout-of-the-day", Clock, Settings ])
            "every screen's address leads back to it"
          <|
            \route ->
                Url.fromString ("http://localhost" ++ Route.toHref route)
                    |> Maybe.map Route.fromUrl
                    |> Expect.equal (Just route)
        , Test.test "an unknown address leads to today" <|
            \() ->
                Url.fromString "http://localhost/nowhere"
                    |> Maybe.map Route.fromUrl
                    |> Expect.equal (Just Today)
        ]
