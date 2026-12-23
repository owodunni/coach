module Fuzzers exposing (format, part, workout, workouts)

import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Fuzz exposing (Fuzzer)
import Timer.Format exposing (Format(..))
import Workouts.Part exposing (Kind(..), Movement, Part)
import Workouts.Workout exposing (Company(..), Workout)


format : Fuzzer Format
format =
    Fuzz.oneOf
        [ Fuzz.map2 (\rounds seconds -> ForTime { rounds = rounds, capSeconds = seconds }) roundCount secondCount
        , Fuzz.map (\seconds -> Amrap { seconds = seconds }) secondCount
        , Fuzz.map2 (\rounds seconds -> Emom { rounds = rounds, everySeconds = seconds }) roundCount secondCount
        , Fuzz.map3 (\rounds work rest -> Intervals { rounds = rounds, workSeconds = work, restSeconds = rest }) roundCount secondCount secondCount
        ]


roundCount : Fuzzer Int
roundCount =
    Fuzz.intRange 1 12


secondCount : Fuzzer Int
secondCount =
    Fuzz.intRange 1 1800


workout : Fuzzer Workout
workout =
    Fuzz.map2 (Workout "test" "Test workout")
        (Fuzz.oneOfValues [ Solo, WithPartner ])
        (Fuzz.pair part (Fuzz.listOfLengthBetween 0 3 part))


part : Fuzzer Part
part =
    Fuzz.map3 Part
        (Fuzz.oneOfValues [ WarmUp, Skill, Strength, Metcon ])
        format
        (Fuzz.listOfLengthBetween 1 3 movement)


movement : Fuzzer Movement
movement =
    Fuzz.map (Movement "10") exercise


exercise : Fuzzer Exercise
exercise =
    Fuzz.listOfLengthBetween 0 2 (Fuzz.oneOfValues Equipment.all)
        |> Fuzz.map
            (\equipment ->
                { id = "test", name = "Tests", equipment = equipment, summary = "", steps = [], skills = [], scalings = [], substitutes = [] }
            )


workouts : Fuzzer (List Workout)
workouts =
    Fuzz.listOfLengthBetween 0 8 workout
        |> Fuzz.map (List.indexedMap (\index found -> { found | id = String.fromInt index }))
