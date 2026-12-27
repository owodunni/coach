module Workouts.Filter exposing (Filter, TimeLimit(..), choiceCount, describe, fillsTime, fitsBesidesEquipment, fitsBlock, hasTimeFor, init, matches, nothingFits, secondsLeft, setEquipment, timeName, toggleTime)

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
    { time : Maybe TimeLimit
    , equipment : List String
    , company : Company
    }


type TimeLimit
    = Minutes Int
    | MinutesOrMore Int


init : Filter
init =
    { time = Nothing, equipment = [], company = Solo }


toggleTime : TimeLimit -> Filter -> Filter
toggleTime time filter =
    { filter
        | time =
            if filter.time == Just time then
                Nothing

            else
                Just time
    }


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
    fitsBesidesEquipment filter block
        && hasEquipment filter (Prescription.allSets block.prescription)


fitsBesidesEquipment : Filter -> Block -> Bool
fitsBesidesEquipment filter block =
    hasTimeFor filter [ block ]
        && (block.company == Solo || block.company == filter.company)


hasEquipment : Filter -> List Set -> Bool
hasEquipment filter =
    List.all (Set.canBeDoneWith filter.equipment)


hasTimeFor : Filter -> List Block -> Bool
hasTimeFor filter blocks =
    secondsLeft filter blocks |> Maybe.map (\seconds -> seconds >= 0) |> Maybe.withDefault True


{-| After these blocks. Nothing when there is no limit.
-}
secondsLeft : Filter -> List Block -> Maybe Int
secondsLeft filter blocks =
    case filter.time of
        Just (Minutes minutes) ->
            Just (minutes * 60 - (blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum))

        _ ->
            Nothing


{-| Half is enough: setting up and resting between blocks take time that no clock counts.
-}
fillsTime : Filter -> Workout -> Bool
fillsTime filter workout =
    case filter.time of
        Just (MinutesOrMore minutes) ->
            Workout.totalSeconds workout * 2 >= minutes * 60

        _ ->
            True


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
    [ filter.time |> Maybe.map timeName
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
        Minutes minutes ->
            String.fromInt minutes ++ " min"

        MinutesOrMore minutes ->
            String.fromInt minutes ++ "+ min"


nothingFits : String
nothingFits =
    "No workout fits. Change the time or add equipment."
