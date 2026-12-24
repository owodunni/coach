module Workouts.FavouritesTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Block exposing (Kind(..), MainKind(..), unnamed)
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Favourites"
        [ Test.fuzz2 Fuzzers.favourites Fuzzers.workouts "what needs a favourite comes twice as often, once there is room for it" <|
            \favourites workouts ->
                let
                    ( liked, others ) =
                        List.partition (needsOneOf favourites) workouts

                    times : Workout -> Int
                    times workout =
                        Favourites.moreOften favourites workouts |> List.filter ((==) workout) |> List.length
                in
                ( List.map times liked, List.map times others )
                    |> Expect.equal
                        ( List.map
                            (always
                                (if List.length others < 2 then
                                    1

                                 else
                                    2
                                )
                            )
                            liked
                        , List.map (always 1) others
                        )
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
                ( Favourites.moreOften Favourites.none workouts, Favourites.first Favourites.none workouts )
                    |> Expect.equal ( workouts, workouts )
        , Test.test "what needs a favourite comes first, and the rest stays in order" <|
            \() ->
                [ workoutWith "squats" Exercises.airSquat, workoutWith "swings" Exercises.kettlebellSwing, workoutWith "deadlifts" Exercises.deadlift ]
                    |> Favourites.first (Favourites.fromIds [ Equipment.barbell.id ])
                    |> List.map .id
                    |> Expect.equal [ "deadlifts", "squats", "swings" ]
        , Test.fuzz2 (Fuzz.oneOfValues Equipment.all) Fuzzers.favourites "a star goes on and off" <|
            \{ id } favourites ->
                Favourites.toggle id favourites
                    |> Favourites.has id
                    |> Expect.equal (not (Favourites.has id favourites))
        ]


needsOneOf : Favourites -> Workout -> Bool
needsOneOf favourites workout =
    Workout.equipment workout |> List.any (\{ id } -> Favourites.has id favourites)


workoutWith : String -> Exercise -> Workout
workoutWith id exercise =
    { id = id
    , name = id
    , blocks = ( unnamed (Main Metcon) { format = Amrap { seconds = 60 }, rounds = ( ( Set.reps 1 exercise, [] ), [] ) }, [] )
    }
