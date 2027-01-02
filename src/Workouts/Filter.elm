module Workouts.Filter exposing (Filter, Setting(..), Time(..), allTimes, allows, askedTimes, choiceCount, chosenEquipment, describe, evenWhenOff, fillsTime, fits, fitsBesidesEquipment, hasStyle, hasTimeFor, init, lengths, limits, matches, matchesBesidesEquipment, nothingFits, offeredKinds, perTime, shortestLimitFor, timeLabel, timesInShort, toggleKind, toggleStyle, toggleTime, turnOff, whenOn)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Id exposing (EquipmentId)
import List.Extra as List
import NonEmpty
import Workouts.Block as Block exposing (Block, Company(..), Kind)
import Workouts.Prescription as Prescription
import Workouts.Style as Style exposing (Style)
import Workouts.Workout as Workout exposing (Workout)


{-| The equipment is what you have, by its id, so that you still have it when its name changes.
Without styles, any that comes unasked will do, and without times, any length. All of those come to the same
as none (`asked`). The times are in the order in which they are offered. We keep the kinds of blocks you do not want,
so that a kind we add later is in your workouts.
-}
type alias Filter =
    { times : List Time
    , equipment : List EquipmentId
    , company : Company
    , styles : List Style
    , kindsLeftOut : List Kind
    }


{-| In minutes. The shortest limit has everything within it, however short. With an hour or more, you want what
takes longer than the longest limit.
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
    { times = [], equipment = [], company = Solo, styles = [], kindsLeftOut = [] }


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


toggleKind : Kind -> Filter -> Filter
toggleKind kind filter =
    { filter | kindsLeftOut = List.filter (\offered -> List.member offered filter.kindsLeftOut /= (offered == kind)) offeredKinds }


{-| Every workout has a main block, so you cannot leave those out.
-}
offeredKinds : List Kind
offeredKinds =
    List.filter (Block.isMainKind >> not) Block.allKinds


allows : Filter -> Kind -> Bool
allows { kindsLeftOut } kind =
    not (List.member kind kindsLeftOut)


toggleTime : Time -> Filter -> Filter
toggleTime time filter =
    { filter | times = List.filter (\offered -> List.member offered filter.times /= (offered == time)) allTimes }


{-| Who chooses everything rules out nothing, just as who chooses nothing.
-}
asked : List a -> List a -> List a
asked offered chosen =
    if List.all (\option -> List.member option chosen) offered then
        []

    else
        chosen


askedTimes : Filter -> List Time
askedTimes { times } =
    asked allTimes times


askedStyles : Filter -> List Style
askedStyles { styles } =
    if List.all Style.comesUnasked styles then
        asked (List.filter Style.comesUnasked Style.all) styles

    else
        styles


matches : Filter -> Workout -> Bool
matches filter workout =
    matchesBesidesEquipment filter workout && List.all (Prescription.canBeDoneWith filter.equipment) (Workout.prescriptions workout)


matchesBesidesEquipment : Filter -> Workout -> Bool
matchesBesidesEquipment filter workout =
    fillsTime filter (NonEmpty.toList workout.blocks)
        && (Workout.company workout == filter.company)
        && hasStyle filter (NonEmpty.toList workout.blocks)
        && List.all (.kind >> allows filter) (NonEmpty.toList workout.blocks)


fits : Filter -> Block -> Bool
fits filter block =
    fitsBesidesEquipment filter block && Prescription.canBeDoneWith filter.equipment block.prescription


{-| Partners can also do a block that is for one.
-}
fitsBesidesEquipment : Filter -> Block -> Bool
fitsBesidesEquipment filter block =
    allows filter block.kind
        && hasTimeFor filter [ block ]
        && (block.company == Solo || block.company == filter.company)


{-| For the blocks of one workout together. One that does not come unasked has to be chosen, also when other main blocks
make the workout CrossFit.
-}
hasStyle : Filter -> List Block -> Bool
hasStyle filter blocks =
    let
        styles : List Style
        styles =
            askedStyles filter

        mayCome : Block -> Bool
        mayCome { style } =
            Style.comesUnasked style || List.member style styles
    in
    (List.isEmpty styles || List.member (Workout.style blocks) styles)
        && List.all mayCome (List.filter Block.isMain blocks)


{-| In the longest of the times, while there may still come more blocks.
-}
hasTimeFor : Filter -> List Block -> Bool
hasTimeFor filter blocks =
    let
        times : List Time
        times =
            askedTimes filter
    in
    List.isEmpty times || List.any (isLongEnoughFor blocks) times


isLongEnoughFor : List Block -> Time -> Bool
isLongEnoughFor blocks time =
    case time of
        UpTo minutes ->
            Workout.totalSeconds blocks <= minutes * 60

        HourOrMore ->
            True


{-| Half is enough: setting up and resting between blocks take time that no clock counts. The shortest limit need not
be filled, or no time would find what is shorter.
-}
fillsTime : Filter -> List Block -> Bool
fillsTime filter blocks =
    let
        times : List Time
        times =
            askedTimes filter

        isFilled : Time -> Bool
        isFilled time =
            case time of
                UpTo minutes ->
                    minutes <= shortestLimit || Workout.totalSeconds blocks * 2 >= minutes * 60

                HourOrMore ->
                    Workout.totalSeconds blocks > longestLimit * 60
    in
    List.isEmpty times || List.any (\time -> isLongEnoughFor blocks time && isFilled time) times


{-| In minutes, and nothing when only an hour or more will do, as that has no end.
-}
shortestLimitFor : Filter -> List Block -> Maybe Int
shortestLimitFor filter blocks =
    askedTimes filter |> List.filter (isLongEnoughFor blocks) |> List.filterMap (interval >> .to) |> List.head


{-| A workout for one of the times is composed as if you had chosen only that one, so that another choice adds
workouts and takes none away, until you have them all.
-}
perTime : Filter -> List Filter
perTime filter =
    case askedTimes filter of
        [] ->
            [ filter ]

        times ->
            List.map (\time -> { filter | times = [ time ] }) times


limits : List Int
limits =
    [ 15, 30, 45 ]


shortestLimit : Int
shortestLimit =
    List.minimum limits |> Maybe.withDefault 0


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
choiceCount offered filter =
    List.length (chosenEquipment offered filter)
        + List.length (List.filter identity [ askedTimes filter /= init.times, filter.company /= init.company, askedStyles filter /= init.styles, filter.kindsLeftOut /= init.kindsLeftOut ])


chosenEquipment : List Equipment -> Filter -> List Equipment
chosenEquipment offered { equipment } =
    List.filter (\{ id } -> List.member id equipment) offered


describe : List Equipment -> Filter -> String
describe offered filter =
    [ lengths filter.times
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
        |> List.append (Style.all |> List.filter (\style -> List.member style (askedStyles filter)) |> List.map Style.name)
        |> (\described -> described ++ List.map (\kind -> "No " ++ String.toLower (Block.kindName kind)) filter.kindsLeftOut)
        |> String.join " · "


{-| In minutes, without a start within the shortest limit, and without an end after an hour or more.
-}
type alias Interval =
    { from : Maybe Int, to : Maybe Int }


lengths : List Time -> Maybe String
lengths chosen =
    case asked allTimes chosen of
        [] ->
            Nothing

        times ->
            Just ((times |> List.map interval |> List.foldr join [] |> List.map intervalName |> String.join " or ") ++ " min")


{-| Where there is little room: a time by its name, and several from the shortest workout to the longest. When
those have no limit either, it says what is left out between them, and leaves out the unit to fit.
-}
timesInShort : List Time -> Maybe String
timesInShort chosen =
    case asked allTimes chosen of
        [] ->
            Nothing

        [ time ] ->
            Just (timeLabel time ++ " min")

        first :: others ->
            let
                span : Interval
                span =
                    { from = (interval first).from, to = List.last others |> Maybe.andThen (interval >> .to) }
            in
            Just
                (if span == { from = Nothing, to = Nothing } then
                    first :: others |> List.map interval |> List.foldr join [] |> List.map intervalName |> String.join ", "

                 else
                    intervalName span ++ " min"
                )


interval : Time -> Interval
interval time =
    case time of
        UpTo minutes ->
            { from =
                if minutes <= shortestLimit then
                    Nothing

                else
                    Just ((minutes + 1) // 2)
            , to = Just minutes
            }

        HourOrMore ->
            { from = Just longestLimit, to = Nothing }


join : Interval -> List Interval -> List Interval
join earlier later =
    case later of
        next :: others ->
            if earlier.to |> Maybe.map2 (<=) next.from |> Maybe.withDefault True then
                { earlier | to = next.to } :: others

            else
                earlier :: later

        [] ->
            [ earlier ]


intervalName : Interval -> String
intervalName { from, to } =
    case ( from, to ) of
        ( Just start, Just end ) ->
            String.fromInt start ++ "–" ++ String.fromInt end

        ( Just start, Nothing ) ->
            String.fromInt start ++ "+"

        ( Nothing, Just end ) ->
            "≤" ++ String.fromInt end

        ( Nothing, Nothing ) ->
            "Any"


timeLabel : Time -> String
timeLabel time =
    case time of
        UpTo minutes ->
            if minutes <= shortestLimit then
                "≤" ++ String.fromInt minutes

            else
                String.fromInt minutes

        HourOrMore ->
            "60+"


nothingFits : String
nothingFits =
    "No workout fits. Choose another time or style, or add equipment."
