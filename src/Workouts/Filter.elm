module Workouts.Filter exposing (Filter, TimeLimit(..), choiceCount, describe, fitsBlock, hasTimeFor, init, matches, nothingFits, setEquipment, timeName)

import Exercises.Equipment exposing (Equipment)
import NonEmpty
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.Prescription as Prescription
import Workouts.Set as Set exposing (Set)
import Workouts.Workout as Workout exposing (Workout)


{-| The equipment is what you have, by its id, so that you still have it when its name changes.
-}
type alias Filter =
    { time : TimeLimit
    , equipment : List String
    , company : Company
    }


{-| Any time is what a filter has until you say how much. There is no choice for it.
-}
type TimeLimit
    = AnyTime
    | Minutes Int
    | MinutesOrMore Int


init : Filter
init =
    { time = AnyTime, equipment = [], company = Solo }


setEquipment : List String -> Bool -> Filter -> Filter
setEquipment ids isChosen filter =
    let
        others : List String
        others =
            List.filter (\id -> not (List.member id ids)) filter.equipment
    in
    { filter
        | equipment =
            if isChosen then
                others ++ ids

            else
                others
    }


matches : Filter -> Workout -> Bool
matches filter workout =
    hasTimeFor filter (NonEmpty.toList workout.blocks)
        && fillsTime filter workout
        && (Workout.company workout == filter.company)
        && hasEquipment filter (Workout.sets workout)


{-| Partners can also do a block that is for one.
-}
fitsBlock : Filter -> Block -> Bool
fitsBlock filter block =
    hasTimeFor filter [ block ]
        && (block.company == Solo || block.company == filter.company)
        && hasEquipment filter (Prescription.allSets block.prescription)


hasEquipment : Filter -> List Set -> Bool
hasEquipment filter =
    List.all (Set.canBeDoneWith filter.equipment)


hasTimeFor : Filter -> List Block -> Bool
hasTimeFor filter blocks =
    case filter.time of
        AnyTime ->
            True

        Minutes minutes ->
            (blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum) <= minutes * 60

        MinutesOrMore _ ->
            True


{-| Half of it is enough, because setting up and resting between blocks take time that no clock counts.
-}
fillsTime : Filter -> Workout -> Bool
fillsTime filter workout =
    case filter.time of
        AnyTime ->
            True

        Minutes _ ->
            True

        MinutesOrMore minutes ->
            Workout.totalSeconds workout * 2 >= minutes * 60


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
    [ if filter.time == AnyTime then
        Nothing

      else
        Just (timeName filter.time)
    , Just
        (case chosenEquipment offered filter of
            [] ->
                "No equipment"

            chosen ->
                if List.length chosen <= 3 then
                    chosen |> List.map .name |> String.join ", "

                else
                    String.fromInt (List.length chosen) ++ " pieces of equipment"
        )
    , Just (Block.companyName filter.company)
    ]
        |> List.filterMap identity
        |> String.join " · "


timeName : TimeLimit -> String
timeName time =
    case time of
        AnyTime ->
            "Any time"

        Minutes minutes ->
            String.fromInt minutes ++ " min"

        MinutesOrMore minutes ->
            String.fromInt minutes ++ "+ min"


nothingFits : String
nothingFits =
    "No workout fits. Change the time or add equipment."
