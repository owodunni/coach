module Fuzzers exposing (attempt, filter, format, prescription, workout, workouts)

import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Fuzz exposing (Fuzzer)
import NonEmpty exposing (NonEmpty)
import Timer.Format exposing (Format(..))
import Workouts.Attempt exposing (Attempt, Change(..))
import Workouts.Block exposing (Block, Kind(..), MainBlock, MainKind(..))
import Workouts.Filter exposing (Filter, TimeLimit(..))
import Workouts.Prescription exposing (Prescription, Round)
import Workouts.Set exposing (Load(..), Set, Target(..))
import Workouts.Workout exposing (Company(..), Workout)


format : Fuzzer Format
format =
    Fuzz.oneOf
        [ Fuzz.map2 (\rounds seconds -> ForTime { rounds = rounds, capSeconds = seconds }) roundCount secondCount
        , Fuzz.map (\seconds -> Amrap { seconds = seconds }) secondCount
        , Fuzz.map3 (\rounds rest cap -> RoundsWithRest { rounds = rounds, restSeconds = rest, capSeconds = cap }) roundCount secondCount secondCount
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
    Fuzz.map3 (Workout "test" "Test workout")
        (Fuzz.oneOfValues [ Solo, WithPartner ])
        (Fuzz.maybe prescription)
        (nonEmpty mainBlock)


nonEmpty : Fuzzer a -> Fuzzer (NonEmpty a)
nonEmpty item =
    Fuzz.pair item (Fuzz.listOfLengthBetween 0 2 item)


mainBlock : Fuzzer MainBlock
mainBlock =
    Fuzz.map3 MainBlock (Fuzz.listOfLengthBetween 0 2 prescription) mainKind prescription


mainKind : Fuzzer MainKind
mainKind =
    Fuzz.oneOfValues [ Strength, Metcon ]


attempt : Fuzzer Attempt
attempt =
    Fuzz.map2 Attempt
        (Fuzz.map2 Block (Fuzz.oneOf [ Fuzz.oneOfValues [ WarmUp, SkillBlock ], Fuzz.map Main mainKind ]) prescription)
        (Fuzz.listOfLengthBetween 0 1 (Fuzz.map (\changed -> ( changed, Scale "lighter" )) exercise))


prescription : Fuzzer Prescription
prescription =
    Fuzz.map2 Prescription format (nonEmpty round)


round : Fuzzer Round
round =
    nonEmpty set


set : Fuzzer Set
set =
    Fuzz.map4 Set
        (Fuzz.oneOf
            [ Fuzz.map Reps (Fuzz.intRange 1 100)
            , Fuzz.map Meters (Fuzz.intRange 1 5000)
            , Fuzz.map Calories (Fuzz.intRange 1 100)
            , Fuzz.map Seconds (Fuzz.intRange 1 300)
            , Fuzz.constant AsManyAsYouCan
            ]
        )
        (Fuzz.maybe (Fuzz.oneOfValues [ Heavy, Kilograms { men = 43, women = 30 } ]))
        exercise
        (Fuzz.maybe (Fuzz.oneOfValues [ "slow", "shared" ]))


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


filter : Fuzzer Filter
filter =
    Fuzz.map3 Filter
        (Fuzz.oneOfValues [ AnyTime, Minutes 10, Minutes 20, Minutes 30 ])
        (Equipment.all
            |> List.map (\item -> Fuzz.maybe (Fuzz.constant item))
            |> Fuzz.sequence
            |> Fuzz.map (List.filterMap identity)
        )
        (Fuzz.oneOfValues [ Solo, WithPartner ])
