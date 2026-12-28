module Workouts.Filter exposing (Filter, Setting(..), Time(..), allTimes, choiceCount, chosenEquipment, describe, evenWhenOff, fillsTime, fits, fitsBesidesEquipment, hasStyle, hasTimeFor, init, limits, matches, nothingFits, timeLabel, timeName, toggleStyle, toggleTime, turnOff, whenOn)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Id exposing (EquipmentId)
import NonEmpty
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.Prescription as Prescription
import Workouts.Style as Style exposing (Style)
import Workouts.Workout as Workout exposing (Workout)


{-| The equipment is what you have, by its id, so that you still have it when its name changes.
Without styles, any will do.
-}
type alias Filter =
    { time : Maybe Time
    , equipment : List EquipmentId
    , company : Company
    , styles : List Style
    }


{-| In minutes. With an hour or more, you want what takes longer than the longest limit.
-}
type Time
    = UpTo Int
    | HourOrMore


{-| Off is not the same as a filter that asks for nothing special: that still leaves out the workouts for partners.
-}
type Setting
    = Off { equipment : List EquipmentId }
    | On Filter


init : Filter
init =
    { time = Nothing, equipment = [], company = Solo, styles = [] }


turnOff : Setting -> Setting
turnOff setting =
    Off { equipment = (evenWhenOff setting).equipment }


whenOn : Setting -> Maybe Filter
whenOn setting =
    case setting of
        Off _ ->
            Nothing

        On filter ->
            Just filter


{-| Today shows one workout, so it always needs a filter: without one, it goes by your equipment.
-}
evenWhenOff : Setting -> Filter
evenWhenOff setting =
    case setting of
        Off { equipment } ->
            { init | equipment = equipment }

        On filter ->
            filter


toggleStyle : Style -> Filter -> Filter
toggleStyle style filter =
    { filter | styles = Distinct.toggle style filter.styles }


toggleTime : Time -> Filter -> Filter
toggleTime time filter =
    { filter
        | time =
            if filter.time == Just time then
                Nothing

            else
                Just time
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
        Just (UpTo minutes) ->
            (blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum) <= minutes * 60

        Just HourOrMore ->
            True

        Nothing ->
            True


{-| Half is enough: setting up and resting between blocks take time that no clock counts.
-}
fillsTime : Filter -> Workout -> Bool
fillsTime filter workout =
    case filter.time of
        Just (UpTo minutes) ->
            Workout.totalSeconds workout * 2 >= minutes * 60

        Just HourOrMore ->
            List.all (\limit -> Workout.totalSeconds workout > limit * 60) limits

        Nothing ->
            True


limits : List Int
limits =
    [ 15, 30, 45 ]


allTimes : List Time
allTimes =
    List.map UpTo limits ++ [ HourOrMore ]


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


timeName : Time -> String
timeName time =
    timeLabel time ++ " min"


timeLabel : Time -> String
timeLabel time =
    case time of
        UpTo minutes ->
            String.fromInt minutes

        HourOrMore ->
            "60+"


nothingFits : String
nothingFits =
    "No workout fits. Change the time or the style, or add equipment."
