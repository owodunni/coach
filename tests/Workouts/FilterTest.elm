module Workouts.FilterTest exposing (suite)

import Exercises.Equipment exposing (choose)
import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import NonEmpty
import Samples
import Test exposing (Test)
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Filter as Filter exposing (Filter, Time(..))
import Workouts.Prescription as Prescription
import Workouts.Set as Set
import Workouts.Style as Style exposing (Style)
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
                        , \() -> NonEmpty.toList workout.blocks |> List.filter (\block -> List.member block.kind chosen.kindsLeftOut) |> Expect.equal []
                        ]
                        ()

                else
                    Expect.pass
        , Test.fuzz2 Fuzzers.filter Fuzzers.workout "a workout has to fit one of the times, and ≤15 has everything that is shorter" <|
            \chosen workout ->
                Filter.fillsTime chosen (NonEmpty.toList workout.blocks)
                    |> Expect.equal
                        (List.isEmpty chosen.times
                            || (chosen.times == Filter.allTimes)
                            || List.any (takes (Workout.totalSeconds (NonEmpty.toList workout.blocks))) chosen.times
                        )
        , Test.test "says how long the workouts take that fit, without a gap where the times meet" <|
            \() ->
                [ [], [ UpTo 15 ], [ UpTo 30 ], [ HourOrMore ], [ UpTo 15, UpTo 30 ], [ UpTo 15, UpTo 45 ], [ UpTo 15, UpTo 30, HourOrMore ], Filter.allTimes ]
                    |> List.map (\times -> ( Filter.lengths times, Filter.timesInShort times ))
                    |> Expect.equal
                        [ ( Nothing, Nothing )
                        , ( Just "≤15 min", Just "≤15 min" )
                        , ( Just "15–30 min", Just "30 min" )
                        , ( Just "45+ min", Just "60+ min" )
                        , ( Just "≤30 min", Just "≤30 min" )
                        , ( Just "≤15 or 23–45 min", Just "≤45 min" )
                        , ( Just "≤30 or 45+ min", Just "≤30, 45+" )
                        , ( Nothing, Nothing )
                        ]
        , Test.fuzz2 Fuzzers.filter Fuzzers.workout "choosing every time, and every style that comes unasked, is the same as choosing none" <|
            \chosen workout ->
                let
                    outcome : Filter -> ( ( List Bool, Maybe Int ), Int, String )
                    outcome filter =
                        ( ( [ Filter.matches filter workout, Filter.hasTimeFor filter (NonEmpty.toList workout.blocks) ], Filter.shortestLimitFor filter (NonEmpty.toList workout.blocks) )
                        , Filter.choiceCount Equipment.all filter
                        , Filter.describe Equipment.all filter
                        )
                in
                outcome { chosen | times = Filter.allTimes, styles = List.filter Style.comesUnasked Style.all }
                    |> Expect.equal (outcome { chosen | times = [], styles = [] })
        , Test.test "yoga only comes when you choose it, also in a workout that has something else" <|
            \() ->
                let
                    yoga : Block
                    yoga =
                        styled (Main Flow) Style.Yoga

                    chosen : Filter
                    chosen =
                        Filter.init

                    fitting : List Style -> List Bool
                    fitting styles =
                        [ [ yoga ], [ styled (Main Strength) Style.CrossFit, yoga ] ]
                            |> List.map (Filter.hasStyle { chosen | styles = styles })
                in
                [ [], [ Style.CrossFit ], List.filter Style.comesUnasked Style.all, [ Style.Yoga ], [ Style.CrossFit, Style.Yoga ], Style.all ]
                    |> List.map fitting
                    |> Expect.equal [ [ False, False ], [ False, False ], [ False, False ], [ True, False ], [ True, True ], [ True, True ] ]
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


styled : Kind -> Style -> Block
styled kind style =
    let
        block : Block
        block =
            Block.unnamed kind (Samples.amrap 600 [ Set.reps 5 Exercises.pullUp ])
    in
    { block | style = style }


takes : Int -> Time -> Bool
takes seconds time =
    case time of
        UpTo minutes ->
            seconds <= minutes * 60 && (minutes == 15 || seconds >= minutes * 30)

        HourOrMore ->
            seconds > 45 * 60
