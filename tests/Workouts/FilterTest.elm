module Workouts.FilterTest exposing (suite)

import Exercises.Equipment exposing (choose)
import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Timer.Format as Format
import Workouts.Filter as Filter exposing (TimeLimit(..))
import Workouts.Set as Set
import Workouts.Workout as Workout


suite : Test
suite =
    Test.describe "Workouts.Filter"
        [ Test.fuzz2 Fuzzers.filter Fuzzers.workout "fits the time, equipment and company you have" <|
            \chosen workout ->
                if Filter.matches chosen workout then
                    Expect.all
                        [ \() -> Workout.company workout |> Expect.equal chosen.company
                        , \() -> Workout.sets workout |> List.filter (Set.canBeDoneWith chosen.equipment >> not) |> Expect.equal []
                        , \() -> Workout.prescriptions workout |> List.concatMap (.format >> Format.equipment) |> List.filter (\{ id } -> not (List.member id chosen.equipment)) |> Expect.equal []
                        , \() -> List.isEmpty chosen.styles || List.member (Workout.style (NonEmpty.toList workout.blocks)) chosen.styles |> Expect.equal True
                        , \() ->
                            case chosen.time of
                                Just (Minutes minutes) ->
                                    Workout.totalSeconds workout |> Expect.atMost (minutes * 60)

                                Just (MinutesOrMore minutes) ->
                                    Workout.totalSeconds workout |> Expect.atLeast (minutes * 30)

                                Nothing ->
                                    Expect.pass
                        ]
                        ()

                else
                    Expect.pass
        , Test.test "one of the options is enough" <|
            \() ->
                [ [], [ "pull-up-bar" ], [ "kettlebell" ], [ "barbell" ] ]
                    |> List.map (\owned -> Set.reps 5 Exercises.pullUp |> Set.withOption Exercises.kettlebellSwing |> Set.canBeDoneWith owned)
                    |> Expect.equal [ False, True, True, False ]
        , Test.fuzz2 (Fuzz.oneOfValues Equipment.all) Fuzzers.filter "equipment you do not have any more leaves the rest, and nothing is there twice" <|
            \item chosen ->
                chosen
                    |> choose [ item ] True
                    |> choose [ item ] True
                    |> Expect.all
                        [ .equipment >> List.filter ((==) item.id) >> Expect.equal [ item.id ]
                        , choose [ item ] False >> .equipment >> Expect.equal (List.filter ((/=) item.id) chosen.equipment)
                        ]
        ]
