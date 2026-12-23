module Workouts.Filter exposing (Filter, TimeLimit(..), choiceCount, describe, fitsBlock, hasTimeFor, init, matches, nothingFits, timeName, toggleEquipment)

import Exercises.Equipment as Equipment exposing (Equipment)
import NonEmpty
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.Workout as Workout exposing (Workout)


type alias Filter =
    { time : TimeLimit
    , equipment : List Equipment
    , company : Company
    }


type TimeLimit
    = AnyTime
    | Minutes Int


init : Filter
init =
    { time = AnyTime, equipment = [], company = Solo }


toggleEquipment : Equipment -> Filter -> Filter
toggleEquipment item filter =
    if List.member item filter.equipment then
        { filter | equipment = List.filter ((/=) item) filter.equipment }

    else
        { filter | equipment = item :: filter.equipment }


matches : Filter -> Workout -> Bool
matches filter workout =
    hasTimeFor filter (NonEmpty.toList workout.blocks)
        && (Workout.company workout == filter.company)
        && hasEquipment filter (Workout.equipment workout)


{-| Partners can also do a block that is for one.
-}
fitsBlock : Filter -> Block -> Bool
fitsBlock filter block =
    hasTimeFor filter [ block ]
        && (block.company == Solo || block.company == filter.company)
        && hasEquipment filter (Block.equipment block)


hasEquipment : Filter -> List Equipment -> Bool
hasEquipment filter =
    List.all (\item -> List.member item filter.equipment)


hasTimeFor : Filter -> List Block -> Bool
hasTimeFor filter blocks =
    case filter.time of
        AnyTime ->
            True

        Minutes minutes ->
            (blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum) <= minutes * 60


{-| How many choices differ from what a filter starts out with.
-}
choiceCount : Filter -> Int
choiceCount { time, equipment, company } =
    List.length equipment
        + List.length (List.filter identity [ time /= init.time, company /= init.company ])


describe : Filter -> String
describe filter =
    String.join " · "
        [ timeName filter.time
        , case filter.equipment of
            [] ->
                "No equipment"

            chosen ->
                Equipment.all
                    |> List.filter (\item -> List.member item chosen)
                    |> List.map Equipment.name
                    |> String.join ", "
        , Block.companyName filter.company
        ]


timeName : TimeLimit -> String
timeName time =
    case time of
        AnyTime ->
            "Any time"

        Minutes minutes ->
            String.fromInt minutes ++ " min"


nothingFits : String
nothingFits =
    "No workout fits. Allow more time or add equipment."
