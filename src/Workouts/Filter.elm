module Workouts.Filter exposing (Filter, TimeLimit(..), choiceCount, describe, fillsTime, fits, fitsBesidesEquipment, hasStyle, hasTimeFor, init, matches, nothingFits, timeName, toggleStyle, toggleTime)

import Exercises.Equipment exposing (Equipment)
import NonEmpty
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.Prescription as Prescription
import Workouts.Style as Style exposing (Style)
import Workouts.Workout as Workout exposing (Workout)


{-| The equipment is what you have, by its id, so that you still have it when its name changes. Without
styles, any will do.
-}
type alias Filter =
    { time : Maybe TimeLimit
    , equipment : List String
    , company : Company
    , styles : List Style
    }


type TimeLimit
    = Minutes Int
    | MinutesOrMore Int


init : Filter
init =
    { time = Nothing, equipment = [], company = Solo, styles = [] }


toggleTime : TimeLimit -> Filter -> Filter
toggleTime time filter =
    { filter
        | time =
            if filter.time == Just time then
                Nothing

            else
                Just time
    }


toggleStyle : Style -> Filter -> Filter
toggleStyle style filter =
    { filter
        | styles =
            if List.member style filter.styles then
                List.filter ((/=) style) filter.styles

            else
                style :: filter.styles
    }


matches : Filter -> Workout -> Bool
matches filter workout =
    hasTimeFor filter (NonEmpty.toList workout.blocks)
        && fillsTime filter workout
        && (Workout.company workout == filter.company)
        && hasStyle filter (NonEmpty.toList workout.blocks)
        && List.all (Prescription.canBeDoneWith filter.equipment) (Workout.prescriptions workout)


fits : Filter -> Block -> Bool
fits filter block =
    fitsBesidesEquipment filter block && Prescription.canBeDoneWith filter.equipment block.prescription


{-| Partners can also do a block that is for one.
-}
fitsBesidesEquipment : Filter -> Block -> Bool
fitsBesidesEquipment filter block =
    hasTimeFor filter [ block ]
        && (block.company == Solo || block.company == filter.company)


{-| For the blocks of one workout together.
-}
hasStyle : Filter -> List Block -> Bool
hasStyle { styles } blocks =
    List.isEmpty styles || List.member (Workout.style blocks) styles


hasTimeFor : Filter -> List Block -> Bool
hasTimeFor filter blocks =
    case filter.time of
        Just (Minutes minutes) ->
            (blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum) <= minutes * 60

        _ ->
            True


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
choiceCount offered ({ time, company, styles } as filter) =
    List.length (chosenEquipment offered filter)
        + List.length (List.filter identity [ time /= init.time, company /= init.company, styles /= init.styles ])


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
        |> List.append (Style.all |> List.filter (\style -> List.member style filter.styles) |> List.map Style.name)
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
    "No workout fits. Change the time or the style, or add equipment."
