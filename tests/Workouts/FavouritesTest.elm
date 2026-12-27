module Workouts.FavouritesTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Favourites"
        [ Test.fuzz2 Fuzzers.favourites Fuzzers.workouts "what needs a favourite comes twice as often, once there is room for it" <|
            \favourites workouts ->
                let
                    ( withFavourite, others ) =
                        List.partition (needsOneOf favourites) workouts

                    times : Workout -> Int
                    times workout =
                        Favourites.moreOften favourites workouts |> List.filter ((==) workout) |> List.length
                in
                Expect.all
                    [ \() -> List.map times others |> Expect.equal (List.map (always 1) others)
                    , \() -> List.map times withFavourite |> Expect.equal (List.map (always (clamp 1 2 (List.length others))) withFavourite)
                    ]
                    ()
        , Test.fuzz2 Fuzzers.favourites Fuzzers.workouts "no workout comes right after itself, also going round" <|
            \favourites workouts ->
                case Favourites.moreOften favourites workouts |> NonEmpty.fromList of
                    Just ( first, second :: others ) ->
                        List.map2 (\one next -> one.id == next.id) (first :: second :: others) (second :: others ++ [ first ])
                            |> List.member True
                            |> Expect.equal False

                    _ ->
                        Expect.pass
        , Test.fuzz Fuzzers.workouts "without favourites nothing changes" <|
            \workouts ->
                Favourites.moreOften Favourites.none workouts
                    |> Expect.equal workouts
        , Test.fuzz2 (Fuzz.oneOfValues Equipment.all) Fuzzers.favourites "a star goes on and off" <|
            \{ id } favourites ->
                Favourites.toggle id favourites
                    |> Favourites.has id
                    |> Expect.equal (not (Favourites.has id favourites))
        ]


needsOneOf : Favourites -> Workout -> Bool
needsOneOf favourites workout =
    Workout.equipment workout |> List.any (\{ id } -> Favourites.has id favourites)
