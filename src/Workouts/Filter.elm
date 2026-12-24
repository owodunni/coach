module Workouts.Filter exposing (Filter, TimeLimit(..), choiceCount, describe, fitsBlock, hasTimeFor, init, matches, nothingFits, setEquipment, timeName)

import Exercises.Equipment exposing (Equipment)
import NonEmpty
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.Workout as Workout exposing (Workout)


{-| The equipment is what you have, by its id, so that you still have it when its name changes.
-}
type alias Filter =
    { time : TimeLimit
    , equipment : List String
    , company : Company
    }


type TimeLimit
    = AnyTime
    | Minutes Int


init : Filter
init =
    { time = AnyTime, equipment = [], company = Solo }


{-| Whether you have these, whatever else you have.
-}
setEquipment : List String -> Bool -> Filter -> Filter
setEquipment ids isHad filter =
    let
        others : List String
        others =
            List.filter (\id -> not (List.member id ids)) filter.equipment
    in
    { filter
        | equipment =
            if isHad then
                others ++ ids

            else
                others
    }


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
    List.all (\{ id } -> List.member id filter.equipment)


hasTimeFor : Filter -> List Block -> Bool
hasTimeFor filter blocks =
    case filter.time of
        AnyTime ->
            True

        Minutes minutes ->
            (blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum) <= minutes * 60


{-| How many choices differ from what a filter starts out with. Only equipment that is offered counts: you
cannot see any other.
-}
choiceCount : List Equipment -> Filter -> Int
choiceCount offered ({ time, company } as filter) =
    List.length (chosenEquipment offered filter)
        + List.length (List.filter identity [ time /= init.time, company /= init.company ])


chosenEquipment : List Equipment -> Filter -> List Equipment
chosenEquipment offered { equipment } =
    List.filter (\{ id } -> List.member id equipment) offered


describe : List Equipment -> Filter -> String
describe offered filter =
    String.join " · "
        [ timeName filter.time
        , case chosenEquipment offered filter of
            [] ->
                "No equipment"

            chosen ->
                if List.length chosen <= 3 then
                    chosen |> List.map .name |> String.join ", "

                else
                    String.fromInt (List.length chosen) ++ " kinds of equipment"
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
