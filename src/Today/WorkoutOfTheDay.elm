module Today.WorkoutOfTheDay exposing (Candidate, From, Prepared, Recommendations, Turn, Wait(..), Wanted, candidate, choose, fittingWithComposed, inOrder, inOrderOfTurn, inTurns, keepToday, notYet, prepare, recommended, refresh, shelf, weight)

import ById exposing (ById)
import Date exposing (Date)
import Exercises.Exercise exposing (Exercise)
import Id exposing (BlockId, WorkoutId)
import Library.Collection exposing (Collection)
import NonEmpty
import Preferences.Preference exposing (Chosen)
import Random
import Remembered exposing (Remembered)
import Set exposing (Set)
import Today.Choices as Choices exposing (Choices)
import Today.History as History exposing (History)
import Today.LastDays as LastDays exposing (Day)
import Today.Steering as Steering
import Workouts.Attempt as Attempt
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.BlockId as BlockId
import Workouts.Composer as Composer
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.MadePossible as MadePossible
import Workouts.Results as Results exposing (Results)
import Workouts.Set exposing (Possible)
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


{-| The workout of the day comes first, and then those you get when you ask for another. They are kept because composing
goes through the whole library. What does not depend on the filter is kept apart, as you change the filter several times in
a row.
-}
type Recommendations
    = Recommendations
        { prepared : Remembered PreparedFrom (Maybe Prepared)
        , recommended : Remembered RecommendedFrom Recommended
        }


type alias Recommended =
    { workouts : List Workout, shelf : WarmedUp.Shelf }


type alias From =
    { date : Maybe Date, choices : Maybe Choices, collection : Collection, results : Maybe Results, history : Maybe History, filter : Filter, favourites : Favourites, avoided : Chosen }


type alias PreparedFrom =
    { choices : Maybe Choices, collection : Collection }


type alias RecommendedFrom =
    { date : Maybe Date, preparedFrom : PreparedFrom, lastDays : List Day, filter : Filter, favourites : Favourites, avoided : Chosen }


notYet : Recommendations
notYet =
    Recommendations { prepared = Remembered.notYet Nothing, recommended = Remembered.notYet nothingYet }


nothingYet : Recommended
nothingYet =
    { workouts = [], shelf = { filter = Filter.init, blocks = [] } }


recommended : Recommendations -> List Workout
recommended (Recommendations recommendations) =
    (Remembered.value recommendations.recommended).workouts


{-| What Coach can put in today's workout, such as another warm-up.
-}
shelf : Recommendations -> WarmedUp.Shelf
shelf (Recommendations recommendations) =
    (Remembered.value recommendations.recommended).shelf


{-| Today's workout as it is once you avoid something else, or nothing when it cannot stay.
-}
keepToday : { before : Chosen, after : Chosen } -> Date -> Recommendations -> Workout -> Maybe Workout
keepToday { before, after } date recommendations workout =
    if MadePossible.isAffected { before = before, after = after, recommendations = recommended recommendations } workout then
        Nothing

    else
        withoutBlocks date (shelf recommendations) (List.filter (\id -> not (List.member id before.blocks)) after.blocks) workout
            |> Maybe.map .warmedUp


{-| With and without the warm-up that takes the place of one you avoid.
-}
withoutBlocks : Date -> WarmedUp.Shelf -> List BlockId -> Workout -> Maybe { cold : Workout, warmedUp : Workout }
withoutBlocks date { filter, blocks } avoided before =
    if List.isEmpty avoided then
        Just { cold = before, warmedUp = before }

    else
        let
            open : WarmedUp.Shelf
            open =
                { filter = filter, blocks = List.filter (\{ id } -> not (List.member (BlockId.withoutSubstitutes id) avoided)) blocks }
        in
        MadePossible.replaceBlocks { number = numberFor date (WorkoutId.asSaved before.id), shelf = open, avoided = avoided } before
            |> Maybe.map
                (\{ workout, lostWarmUp } ->
                    { cold = workout
                    , warmedUp =
                        if lostWarmUp then
                            WarmedUp.addAgain (numberFor date workout.id) open workout

                        else
                            workout
                    }
                )


refresh : From -> Recommendations -> Recommendations
refresh { date, choices, collection, results, history, filter, favourites, avoided } (Recommendations before) =
    let
        preparedFrom : PreparedFrom
        preparedFrom =
            { choices = Maybe.map Choices.forgetChanged choices, collection = collection }

        prepared : Remembered PreparedFrom (Maybe Prepared)
        prepared =
            Remembered.refresh prepareFrom preparedFrom before.prepared

        lastDays : List Day
        lastDays =
            Maybe.map (\today -> LastDays.before today { collection = collection, results = Maybe.withDefault Results.none results, history = Maybe.withDefault History.none history }) date
                |> Maybe.withDefault []
    in
    Recommendations
        { prepared = prepared
        , recommended =
            Remembered.refresh (recommend (Remembered.value prepared))
                { date = date, preparedFrom = preparedFrom, lastDays = lastDays, filter = filter, favourites = favourites, avoided = avoided }
                before.recommended
        }


prepareFrom : PreparedFrom -> Maybe Prepared
prepareFrom { choices, collection } =
    Maybe.map (Choices.among collection >> prepare) choices


recommend : Maybe Prepared -> RecommendedFrom -> Recommended
recommend maybePrepared { date, lastDays, filter, favourites, avoided } =
    let
        recommendFor : Date -> Prepared -> Recommended
        recommendFor day prepared =
            let
                wanted : Wanted
                wanted =
                    { filter = filter, avoided = avoided }

                onShelf : WarmedUp.Shelf
                onShelf =
                    shelfFor day wanted prepared
            in
            { workouts = fittingWith onShelf day wanted prepared |> inOrder day lastDays favourites
            , shelf = onShelf
            }
    in
    Maybe.map2 recommendFor date maybePrepared |> Maybe.withDefault nothingYet


{-| Workouts that wait equally long. Those that wait for nothing come first.
-}
type alias Turn =
    { waits : Maybe Wait, workouts : List Workout }


type Wait
    = LikeYesterday
    | InTheLastDays { daysAgo : Int }
    | LikeTheDaysBefore


inOrder : Date -> List Day -> Favourites -> List Workout -> List Workout
inOrder date lastDays favourites =
    inTurns lastDays >> List.concatMap (.workouts >> inOrderOfTurn date favourites)


{-| First what is not like yesterday's, of that what you did not have in the last days, and of that what trains something else.
-}
inTurns : List Day -> List Workout -> List Turn
inTurns lastDays workouts =
    let
        ( likeYesterday, others ) =
            List.partition (\workout -> LastDays.isFromYesterday lastDays workout || Steering.isLikeYesterday lastDays workout) workouts

        turns : Maybe Wait -> List Workout -> List Turn
        turns wait =
            LastDays.byTurn lastDays
                >> List.concatMap
                    (\group ->
                        turnsOfHalves (waitFor wait group.lastSeen) group.workouts
                    )

        turnsOfHalves : Maybe Wait -> List Workout -> List Turn
        turnsOfHalves wait group =
            let
                ( better, lesser ) =
                    Steering.betterHalf (Steering.trainedBefore lastDays) group
            in
            [ { waits = wait, workouts = better }
            , { waits = Just (Maybe.withDefault LikeTheDaysBefore wait), workouts = lesser }
            ]

        waitFor : Maybe Wait -> Maybe Int -> Maybe Wait
        waitFor wait lastSeen =
            if wait == Nothing then
                Maybe.map (\daysAgo -> InTheLastDays { daysAgo = daysAgo }) lastSeen

            else
                wait
    in
    turns Nothing others ++ turns (Just LikeYesterday) likeYesterday


inOrderOfTurn : Date -> Favourites -> List Workout -> List Workout
inOrderOfTurn date favourites =
    byChance date favourites >> withoutTwins


type Prepared
    = Prepared { exercises : ById Id.Exercise Exercise, workouts : List Workout, prescribed : Set (List String), blocks : Composer.Prepared }


prepare : { library | exercises : List Exercise, blocks : List Block, workouts : List Workout } -> Prepared
prepare library =
    let
        ( starredComposed, others ) =
            List.partition (.id >> WorkoutId.isComposed) library.workouts

        prescribed : Set (List String)
        prescribed =
            List.filter (.remix >> (==) Nothing) others |> withoutWarmUps
    in
    Prepared
        { exercises = ById.from library.exercises
        , workouts = others ++ besides prescribed starredComposed
        , prescribed = prescribed
        , blocks = Composer.prepare library
        }


type alias Wanted =
    { filter : Filter, avoided : Chosen }


{-| The warm-up can come on top of the time, so it is enough that a workout fits without it.
-}
fittingWithComposed : Date -> Wanted -> Prepared -> List Workout
fittingWithComposed date wanted prepared =
    fittingWith (shelfFor date wanted prepared) date wanted prepared


fittingWith : WarmedUp.Shelf -> Date -> Wanted -> Prepared -> List Workout
fittingWith onShelf date ({ filter, avoided } as wanted) (Prepared { exercises, workouts, prescribed, blocks }) =
    let
        possible : Possible
        possible =
            { equipment = filter.equipment, avoided = avoided.exercises }

        -- Going through the whole shelf for every workout is slow.
        warmUps : WarmedUp.Shelf
        warmUps =
            { onShelf | blocks = List.filter (.kind >> (==) WarmUp) onShelf.blocks }

        warmedUp : Workout -> Workout
        warmedUp workout =
            WarmedUp.add (numberFor date workout.id) warmUps workout

        withSubstitutes : Workout -> Maybe Workout
        withSubstitutes =
            MadePossible.withSubstitutes (\id -> ById.get id exercises) { exercises = possible, substitutes = possible, avoidedBlocks = avoided.blocks }

        fitting : List Workout
        fitting =
            workouts
                |> List.filter (\{ id } -> not (List.member id avoided.workouts))
                |> List.filterMap (withSubstitutes >> Maybe.andThen (withoutBlocks date onShelf avoided.blocks))
                |> List.map (\workout -> { workout | warmedUp = warmedUp workout.warmedUp })
                |> List.filter (\workout -> List.any (Filter.matchesBesidesEquipment filter) [ workout.cold, workout.warmedUp ])
                |> List.map .warmedUp

        starredComposed : List Workout
        starredComposed =
            List.filter (.id >> WorkoutId.isComposed) fitting

        madePossible : Set (List String)
        madePossible =
            List.filter (.id >> WorkoutId.hasSubstitute) fitting |> List.map mainBlocksWithSubstitutes |> Set.fromList
    in
    fitting
        ++ (Composer.compose (composing date wanted) blocks
                |> besides (Set.union prescribed (withoutWarmUps starredComposed))
                |> List.filter (\workout -> not (Set.member (mainBlocksWithSubstitutes workout) madePossible))
                |> List.map warmedUp
           )


shelfFor : Date -> Wanted -> Prepared -> WarmedUp.Shelf
shelfFor date wanted (Prepared { blocks }) =
    { filter = wanted.filter, blocks = Composer.shelfFor (composing date wanted) blocks }


composing : Date -> Wanted -> Composer.Wanted
composing date { filter, avoided } =
    { number = Date.toRataDie date, filter = filter, avoided = avoided }


besides : Set (List String) -> List Workout -> List Workout
besides others =
    List.filter (\workout -> not (Set.member (besidesWarmUp workout) others))


withoutWarmUps : List Workout -> Set (List String)
withoutWarmUps =
    List.map besidesWarmUp >> Set.fromList


besidesWarmUp : Workout -> List String
besidesWarmUp =
    .blocks >> NonEmpty.toList >> List.filter (.kind >> (/=) WarmUp) >> List.map (.id >> Id.toString)


{-| As they are in a composed workout, where a substitute is part of the block.
-}
mainBlocksWithSubstitutes : Workout -> List String
mainBlocksWithSubstitutes workout =
    let
        substitutesIn : Int -> List BlockId.Replaced
        substitutesIn number =
            Workout.changesIn number workout
                |> List.filterMap (\( exercise, change ) -> Attempt.substituteIn change |> Maybe.map (\{ id } -> { exercise = exercise.id, substitute = id }))
    in
    NonEmpty.toList workout.blocks
        |> List.indexedMap (\number block -> { block | id = BlockId.withSubstitutes (substitutesIn number) block.id })
        |> List.filter Block.isMain
        |> List.map (.id >> Id.toString)


{-| Skipping one gives the next, and after the last one the first.
-}
choose : { skipped : Int } -> List Workout -> Maybe Workout
choose { skipped } =
    NonEmpty.fromList >> Maybe.map (NonEmpty.getCycling skipped)


{-| By chance, but it is worked out from the date and the workout, so that it stays all day. Another filter only changes
which workouts are there, and not the order of those that stay.
-}
byChance : Date -> Favourites -> List Workout -> List Workout
byChance date favourites =
    let
        place : Workout -> Float
        place workout =
            -(logBase e (chanceFor date (WorkoutId.asSaved workout.id))) / weight (candidate favourites workout)
    in
    List.map (\workout -> ( place workout, workout )) >> List.sortBy Tuple.first >> List.map Tuple.second


type alias Candidate =
    { isComposed : Bool, hasSubstitute : Bool, needsFavourite : Bool }


candidate : Favourites -> Workout -> Candidate
candidate favourites workout =
    { isComposed = WorkoutId.isComposed workout.id, hasSubstitute = WorkoutId.hasSubstitute workout.id, needsFavourite = Favourites.isNeededFor workout favourites }


{-| A workout that weighs twice as much comes first twice as often. The numbers were tried in a simulation: `docs/results.md`.
-}
weight : Candidate -> Float
weight { isComposed, hasSubstitute, needsFavourite } =
    (if isComposed || hasSubstitute then
        1

     else
        2
    )
        * (if needsFavourite then
            6

           else
            1
          )


{-| Between zero and one.
-}
chanceFor : Date -> WorkoutId -> Float
chanceFor date id =
    Random.initialSeed (numberFor date id)
        |> Random.step (Random.float 0 1)
        |> Tuple.first


{-| It goes by the workout itself, and not by its place in the library, so that deleting another one changes nothing.
-}
numberFor : Date -> WorkoutId -> Int
numberFor date id =
    (String.fromInt (Date.toRataDie date) ++ " " ++ Id.toString id)
        |> String.foldl (\character number -> modBy 2147483647 (number * 31 + Char.toCode character)) 0


{-| "Another workout" should not give the same block once more, such as in a remix, while there is another.
-}
withoutTwins : List Workout -> List Workout
withoutTwins workouts =
    case workouts of
        first :: others ->
            keepApart { last = first, passed = [], done = [ first ] } others

        [] ->
            []


keepApart : { last : Workout, passed : List Workout, done : List Workout } -> List Workout -> List Workout
keepApart { last, passed, done } workouts =
    case workouts of
        next :: others ->
            if LastDays.shareBlock last next then
                keepApart { last = last, passed = next :: passed, done = done } others

            else
                keepApart { last = next, passed = [], done = next :: done } (List.reverse passed ++ others)

        [] ->
            case List.reverse passed of
                next :: others ->
                    keepApart { last = next, passed = [], done = next :: done } others

                [] ->
                    List.reverse done
