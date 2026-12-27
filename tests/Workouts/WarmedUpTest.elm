module Workouts.WarmedUpTest exposing (suite)

import ById
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block, Kind(..))
import Workouts.Composer as Composer
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Library as Library
import Workouts.Remix as Remix exposing (Outcome(..))
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.WarmedUp"
        [ Test.fuzz3 Fuzz.int Fuzzers.filter (Fuzz.pair Fuzzers.workout Fuzzers.blocks) "a workout that fits still does with its warm-up, and is found again" <|
            \number filter ( workout, blocks ) ->
                let
                    warmed : Workout
                    warmed =
                        WarmedUp.add { number = number, filter = filter, warmUps = List.filter (\block -> block.kind == WarmUp && Filter.fits filter block) blocks } workout
                in
                if not (Filter.matches filter workout) || warmed == workout then
                    Expect.equal workout.id (WarmedUp.idWithout warmed.id)

                else
                    Expect.all
                        [ \_ -> Filter.matches filter warmed |> Expect.equal True
                        , \_ -> WarmedUp.find { findWorkout = \id -> ById.find id [ workout ], findBlock = \id -> ById.find id blocks } warmed.id |> Expect.equal (Just warmed)
                        , \_ -> Workout.arrange (NonEmpty.toList warmed.blocks) |> Expect.ok
                        ]
                        ()
        , Test.test "one that is paired comes before the others, and none when there is no time" <|
            \() ->
                [ Nothing, Just (Minutes 24), Just (Minutes 23) ]
                    |> List.map (\time -> WarmedUp.add { number = 0, filter = { init | time = time }, warmUps = [ { general | id = "short" }, forCindy ] } cindy |> .id)
                    |> Expect.equal [ "for-cindy_cindy", "short_cindy", "cindy" ]
        , Test.test "removing it from your own remix leads back to that remix" <|
            \() ->
                let
                    mine : Workout
                    mine =
                        { cindy | id = "own-1", name = "Cindy with push-ups slowly", remix = Just { original = Workout.original cindy, changes = [ ( 0, ( Exercises.pushUp, Scale "slowly" ) ) ] } }
                in
                WarmedUp.add { number = 0, filter = init, warmUps = [ general ] } mine
                    |> (\warmed -> Remix.removeBlock 0 warmed |> Maybe.map (\edit -> Remix.apply { newId = "own-2", findWorkout = always (Just cindy) } edit warmed))
                    |> Expect.equal (Just (Saved mine))
        , Test.test "removing it from a composed workout leads to that workout without it" <|
            \() ->
                let
                    findComposed : String -> Maybe Workout
                    findComposed id =
                        Composer.find id { exercises = Exercises.all, blocks = Library.blocks }
                in
                findComposed "_squat-and-climb_burpee-engine"
                    |> Maybe.andThen (\composed -> Remix.removeBlock 0 composed |> Maybe.map (\edit -> Remix.apply { newId = "own-1", findWorkout = findComposed } edit composed))
                    |> Expect.equal (Just (BackTo { original = "_burpee-engine" }))
        , Test.test "removing it leads back to the workout, and it does not come back when you chose the blocks" <|
            \() ->
                let
                    warmed : Workout
                    warmed =
                        WarmedUp.add { number = 0, filter = init, warmUps = [ general ] } cindy
                in
                Expect.all
                    [ \_ -> Remix.removeBlock 0 warmed |> Maybe.map (\edit -> Remix.apply { newId = "own-1", findWorkout = always (Just cindy) } edit warmed) |> Expect.equal (Just (BackTo { original = "cindy" }))
                    , \_ ->
                        case Remix.removeBlock 0 heavyFives |> Maybe.map (\edit -> Remix.apply { newId = "own-1", findWorkout = always (Just heavyFives) } edit heavyFives) of
                            Just (Saved remix) ->
                                WarmedUp.add { number = 0, filter = init, warmUps = [ general ] } remix |> Expect.equal remix

                            _ ->
                                Expect.fail "Removing a block of its own should make a remix."
                    ]
                    ()
        ]


init : Filter
init =
    Filter.init


general : Block
general =
    Library.blocks |> ById.find "squat-and-climb" |> Maybe.withDefault (NonEmpty.last heavyFives.blocks)


forCindy : Block
forCindy =
    Library.blocks
        |> ById.find "jacks-and-squats"
        |> Maybe.map (\block -> { block | id = "for-cindy", pairings = List.map .id (NonEmpty.toList cindy.blocks) })
        |> Maybe.withDefault general


heavyFives : Workout
heavyFives =
    Library.heavyFives


cindy : Workout
cindy =
    Library.all |> ById.find "cindy" |> Maybe.withDefault heavyFives
