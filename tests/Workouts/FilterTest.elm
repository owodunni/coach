module Workouts.FilterTest exposing (suite)

import Exercises.Equipment exposing (choose)
import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Workouts.Filter as Filter exposing (Time(..))
import Workouts.Prescription as Prescription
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
                        , \() -> Workout.prescriptions workout |> List.filter (Prescription.canBeDoneWith chosen.equipment >> not) |> Expect.equal []
                        , \() -> List.isEmpty chosen.styles || List.member (Workout.style (NonEmpty.toList workout.blocks)) chosen.styles |> Expect.equal True
                        , \() ->
                            case chosen.time of
                                Just (UpTo minutes) ->
                                    Workout.totalSeconds workout |> Expect.all [ Expect.atMost (minutes * 60), Expect.atLeast (minutes * 30) ]

                                Just HourOrMore ->
                                    Workout.totalSeconds workout |> Expect.greaterThan (45 * 60)

                                Nothing ->
                                    Expect.pass
                        ]
                        ()

                else
                    Expect.pass
        , Test.test "one of the options is enough" <|
            \() ->
                [ [], [ Equipment.pullUpBar.id ], [ Equipment.kettlebell.id ], [ Equipment.barbell.id ] ]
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
