module Workouts.Filter exposing (Filter, Setting(..), Time(..), allTimes, choiceCount, chosenEquipment, describe, evenWhenOff, fillsTime, fits, fitsBesidesEquipment, hasStyle, hasTimeFor, init, lengths, limits, matches, nothingFits, perTime, shortestTimeFor, timeLabel, timeName, timesInShort, toggleStyle, toggleTime, turnOff, whenOn)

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
Without styles, any will do, and without times, any length. The times are in the order in which they are offered.
-}
type alias Filter =
    { times : List Time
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
    { times = [], equipment = [], company = Solo, styles = [] }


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
    { filter | times = List.filter (\offered -> List.member offered filter.times /= (offered == time)) allTimes }


matches : Filter -> Workout -> Bool
matches filter workout =
    fillsTime filter (NonEmpty.toList workout.blocks)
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


{-| In the longest of the times, while there may still come more blocks.
-}
hasTimeFor : Filter -> List Block -> Bool
hasTimeFor { times } blocks =
    List.isEmpty times || List.any (isLongEnoughFor blocks) times


isLongEnoughFor : List Block -> Time -> Bool
isLongEnoughFor blocks time =
    case time of
        UpTo minutes ->
            totalSeconds blocks <= minutes * 60

        HourOrMore ->
            True


{-| Half is enough: setting up and resting between blocks take time that no clock counts.
-}
fillsTime : Filter -> List Block -> Bool
fillsTime { times } blocks =
    let
        isFilled : Time -> Bool
        isFilled time =
            case time of
                UpTo minutes ->
                    totalSeconds blocks * 2 >= minutes * 60

                HourOrMore ->
                    totalSeconds blocks > longestLimit * 60
    in
    List.isEmpty times || List.any (\time -> isLongEnoughFor blocks time && isFilled time) times


totalSeconds : List Block -> Int
totalSeconds =
    List.map (.prescription >> .format >> Format.totalSeconds) >> List.sum


{-| Nothing when only an hour or more will do, as that has no end.
-}
shortestTimeFor : List Block -> Filter -> Maybe Time
shortestTimeFor blocks { times } =
    times |> List.filter (\time -> time /= HourOrMore && isLongEnoughFor blocks time) |> List.head


{-| A workout for one of the times is composed as if you had chosen only that one, so that another choice adds
workouts and takes none away.
-}
perTime : Filter -> List Filter
perTime filter =
    if List.isEmpty filter.times then
        [ filter ]

    else
        List.map (\time -> { filter | times = [ time ] }) filter.times


limits : List Int
limits =
    [ 15, 30, 45 ]


longestLimit : Int
longestLimit =
    List.maximum limits |> Maybe.withDefault 0


allTimes : List Time
allTimes =
    List.map UpTo limits ++ [ HourOrMore ]


{-| How many choices differ from what a filter starts out with. Only equipment that is offered counts: you
cannot see any other.
-}
choiceCount : List Equipment -> Filter -> Int
choiceCount offered ({ times, company, styles } as filter) =
    List.length (chosenEquipment offered filter)
        + List.length (List.filter identity [ times /= init.times, company /= init.company, styles /= init.styles ])


chosenEquipment : List Equipment -> Filter -> List Equipment
chosenEquipment offered { equipment } =
    List.filter (\{ id } -> List.member id equipment) offered


describe : List Equipment -> Filter -> String
describe offered filter =
    [ if List.isEmpty filter.times then
        Nothing

      else
        Just (lengths filter.times)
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


{-| In minutes, and without an end after an hour or more.
-}
type alias Interval =
    { from : Int, to : Maybe Int }


{-| How long the workouts take that fit.
-}
lengths : List Time -> String
lengths times =
    if List.isEmpty times then
        "any length"

    else
        (times |> List.map interval |> List.foldr join [] |> List.map intervalName |> String.join " or ") ++ " min"


{-| Where there is little room: a time by its name, and several from the shortest workout to the longest.
-}
timesInShort : List Time -> Maybe String
timesInShort times =
    case times of
        [] ->
            Nothing

        [ time ] ->
            Just (timeName time)

        first :: others ->
            Just (intervalName { from = (interval first).from, to = List.foldl (\time _ -> (interval time).to) Nothing others } ++ " min")


interval : Time -> Interval
interval time =
    case time of
        UpTo minutes ->
            { from = (minutes + 1) // 2, to = Just minutes }

        HourOrMore ->
            { from = longestLimit, to = Nothing }


join : Interval -> List Interval -> List Interval
join earlier later =
    case later of
        next :: others ->
            if earlier.to |> Maybe.map (\end -> end >= next.from) |> Maybe.withDefault True then
                { earlier | to = next.to } :: others

            else
                earlier :: later

        [] ->
            [ earlier ]


intervalName : Interval -> String
intervalName { from, to } =
    case to of
        Just end ->
            String.fromInt from ++ "–" ++ String.fromInt end

        Nothing ->
            String.fromInt from ++ "+"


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
