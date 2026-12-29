module Workouts.FavouritesTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Workouts.Favourites as Favourites


suite : Test
suite =
    Test.describe "Workouts.Favourites"
        [ Test.fuzz2 (Fuzz.oneOfValues Equipment.all) Fuzzers.favourites "a star goes on and off" <|
            \{ id } favourites ->
                Favourites.toggle id favourites
                    |> Favourites.has id
                    |> Expect.equal (not (Favourites.has id favourites))
        ]
