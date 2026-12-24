module Workouts.FilterTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Block as Block exposing (Kind(..))
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Set as Set
import Workouts.Workout as Workout


suite : Test
suite =
    Test.describe "Workouts.Filter"
        [ Test.fuzz2 Fuzzers.filter Fuzzers.workout "never asks for more time, equipment or company than you have" <|
            \chosen workout ->
                if Filter.matches chosen workout then
                    Expect.all
                        [ \() -> Workout.company workout |> Expect.equal chosen.company
                        , \() -> Workout.sets workout |> List.filter (.options >> NonEmpty.toList >> List.all (.equipment >> List.any (\{ id } -> not (List.member id chosen.equipment)))) |> Expect.equal []
                        , \() ->
                            case chosen.time of
                                Minutes minutes ->
                                    Workout.totalSeconds workout |> Expect.atMost (minutes * 60)

                                AnyTime ->
                                    Expect.pass
                        ]
                        ()

                else
                    Expect.pass
        , Test.test "one of the options is enough" <|
            \() ->
                let
                    emptyHanded : Filter
                    emptyHanded =
                        Filter.init

                    fitsWith : List String -> Bool
                    fitsWith owned =
                        Filter.fitsBlock { emptyHanded | equipment = owned }
                            (Block.unnamed WarmUp { format = Amrap { seconds = 60 }, rounds = ( ( Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.kettlebellSwing, [] ), [] ) })
                in
                [ [], [ "pull-up-bar" ], [ "kettlebell" ], [ "barbell" ] ]
                    |> List.map fitsWith
                    |> Expect.equal [ False, True, True, False ]
        , Test.fuzz2 (Fuzz.oneOfValues Equipment.all) Fuzzers.filter "equipment you do not have any more leaves the rest, and nothing is there twice" <|
            \{ id } chosen ->
                chosen
                    |> Filter.setEquipment [ id ] True
                    |> Filter.setEquipment [ id ] True
                    |> Expect.all
                        [ .equipment >> List.filter ((==) id) >> Expect.equal [ id ]
                        , Filter.setEquipment [ id ] False >> .equipment >> Expect.equal (List.filter ((/=) id) chosen.equipment)
                        ]
        ]
