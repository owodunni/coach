module Workouts.MadePossible exposing (Wanted, find, isAffected, replaceBlocks, withSubstitutes)

{-| A workout with what Coach put in the place of the exercises you cannot do, because you avoid them or lack their equipment,
and of the blocks you avoid. It is not saved: its id says what it is made of.
-}

import ById
import Distinct
import Exercises.Exercise exposing (Exercise, Substitute(..))
import Id exposing (BlockId, ExerciseId, Id, WorkoutId)
import List.Extra as List
import Named
import NonEmpty
import Preferences.Preference exposing (Chosen)
import Workouts.Attempt as Attempt exposing (Change)
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockId as BlockId
import Workouts.Prescription as Prescription
import Workouts.Remix as Remix
import Workouts.Set as Set exposing (Possible)
import Workouts.WarmedUp as WarmedUp exposing (Shelf)
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout as Workout exposing (Changes, Original, Remix, Workout)
import Workouts.WorkoutId as WorkoutId exposing (Replaced)


{-| What to replace is what is not possible, and it is replaced by what is. They differ in the list of workouts: that shows what
you avoid, but Coach never puts it in. The blocks you avoid are left as they are, for `replaceBlocks`.
-}
type alias Wanted =
    { exercises : Possible, substitutes : Possible, avoidedBlocks : List BlockId }


{-| Nothing when you cannot do one of the blocks, or when it needs too many substitutes. Strength is about its exercise and its
load, and a substitute would lose both.
-}
withSubstitutes : (ExerciseId -> Maybe Exercise) -> Wanted -> Workout -> Maybe Workout
withSubstitutes findExercise wanted workout =
    let
        replacedIn : Int -> Block -> Block -> Maybe (List Replaced)
        replacedIn number block toDo =
            if Prescription.isPossible wanted.exercises toDo.prescription || List.member (BlockId.withoutSubstitutes block.id) wanted.avoidedBlocks then
                Just []

            else if block.kind == Main Strength || not (Prescription.isPossible wanted.exercises { format = block.prescription.format, rounds = ( [], [] ) }) then
                Nothing

            else
                let
                    inBlock : List ExerciseId
                    inBlock =
                        Prescription.exercises block.prescription |> List.map .id

                    taken : List ExerciseId
                    taken =
                        inBlock ++ List.map .id (Prescription.exercises toDo.prescription)

                    offersFor : Exercise -> List Replaced
                    offersFor { id, substitutes } =
                        List.map (\(Substitute _ substitute) -> substitute) substitutes
                            |> List.filter (\substitute -> not (List.member substitute taken) && isPossible substitute)
                            |> List.map (Replaced number id)
                in
                Prescription.allSets toDo.prescription
                    |> List.map (.options >> NonEmpty.toList)
                    |> List.filter (List.any (Set.isPossible wanted.exercises) >> not)
                    |> Distinct.by (List.map .id)
                    |> List.map (List.filter (\{ id } -> List.member id inBlock) >> List.concatMap offersFor)
                    |> choose []

        isPossible : ExerciseId -> Bool
        isPossible =
            findExercise >> Maybe.map (Set.isPossible wanted.substitutes) >> Maybe.withDefault False

        -- Most of the library stops at the first block that you cannot do.
        replacedFrom : Int -> List Replaced -> List ( Block, Block ) -> Maybe (List Replaced)
        replacedFrom number before blocks =
            case blocks of
                ( block, toDo ) :: others ->
                    case replacedIn number block toDo of
                        Just replaced ->
                            replacedFrom (number + 1) (before ++ replaced) others

                        Nothing ->
                            Nothing

                [] ->
                    Just before
    in
    List.map2 Tuple.pair (NonEmpty.toList workout.blocks) (NonEmpty.toList (Workout.blocksToDo workout))
        |> replacedFrom 0 []
        |> Maybe.andThen (List.singleton >> List.find (List.map .exercise >> WithSubstitutes.areFewEnough))
        |> Maybe.map (replace findExercise workout)


{-| The first offer for each set, unless that leaves none for another. An exercise that is in several sets gets the same one.
-}
choose : List Replaced -> List (List Replaced) -> Maybe (List Replaced)
choose chosen sets =
    case sets of
        offers :: others ->
            if List.any (\{ exercise } -> List.any (.exercise >> (==) exercise) chosen) offers then
                choose chosen others

            else
                chooseFirst chosen others (List.filter (\{ substitute } -> not (List.any (.substitute >> (==) substitute) chosen)) offers)

        [] ->
            Just chosen


chooseFirst : List Replaced -> List (List Replaced) -> List Replaced -> Maybe (List Replaced)
chooseFirst chosen otherSets offers =
    case offers of
        offer :: later ->
            case choose (chosen ++ [ offer ]) otherSets of
                Just all ->
                    Just all

                Nothing ->
                    chooseFirst chosen otherSets later

        [] ->
            Nothing


{-| Nothing when you avoid a main block of it, as that is what the workout is about. Without a cool-down or a skill block
that fits, it goes without. So it does for a warm-up, but `WarmedUp` can add another.
-}
replaceBlocks : { number : Int, shelf : Shelf, avoided : List BlockId } -> Workout -> Maybe { workout : Workout, lostWarmUp : Bool }
replaceBlocks { number, shelf, avoided } workout =
    let
        isAvoided : Block -> Bool
        isAvoided { id } =
            List.member (BlockId.withoutSubstitutes id) avoided

        found : List Block
        found =
            NonEmpty.toList workout.blocks |> List.filter isAvoided |> Distinct.byId

        replacementFor : Block -> Workout -> Maybe Block
        replacementFor block { id, blocks } =
            if block.kind == WarmUp then
                Nothing

            else
                let
                    others : List Block
                    others =
                        NonEmpty.toList blocks |> List.filter (.id >> (/=) block.id)

                    replaced : List ExerciseId
                    replaced =
                        WorkoutId.replacedIn (WarmedUp.idWithout id)

                    offered : List Block
                    offered =
                        List.filter (\offer -> not (List.any (.id >> (==) offer.id) others) && WithSubstitutes.canJoin replaced offer) shelf.blocks
                in
                WarmedUp.fitting { shelf | blocks = offered } block.kind others |> List.head |> Maybe.map (NonEmpty.getCycling number)
    in
    if List.any Block.isMain found then
        Nothing

    else
        let
            after : Workout
            after =
                List.foldl (\block before -> replaceBlock block.id (replacementFor block before) before) workout found
        in
        Just { workout = after, lostWarmUp = List.any (.kind >> (==) WarmUp) found && not (WarmedUp.hasWarmUp after) }


replaceBlock : BlockId -> Maybe Block -> Workout -> Workout
replaceBlock id by workout =
    let
        blocks : List Block
        blocks =
            NonEmpty.toList workout.blocks

        replaceId : WorkoutId -> WorkoutId
        replaceId =
            WorkoutId.withBlock { block = id, by = Maybe.map .id by }

        replaceIn : Maybe { a | id : BlockId } -> List { a | id : BlockId } -> List { a | id : BlockId }
        replaceIn other =
            List.filterMap
                (\each ->
                    if each.id == id then
                        other

                    else
                        Just each
                )

        renumber : Int -> Maybe Int
        renumber number =
            if List.drop number blocks |> List.head |> Maybe.map (.id >> (==) id) |> Maybe.withDefault False then
                Nothing

            else
                Just (List.take number blocks |> replaceIn by |> List.length)

        withRemix : Remix -> Workout -> Workout
        withRemix { original, changes } after =
            let
                originalAfter : Original
                originalAfter =
                    if List.any (.id >> (==) id) original.blocks then
                        { original | id = replaceId original.id, blocks = replaceIn (Maybe.map Named.from by) original.blocks }

                    else
                        original

                changesAfter : Changes
                changesAfter =
                    List.filterMap (\( number, change ) -> renumber number |> Maybe.map (\moved -> ( moved, change ))) changes
            in
            { after
                | name = Remix.nameOf originalAfter changesAfter (NonEmpty.toList after.blocks)
                , remix = Just { original = originalAfter, changes = changesAfter }
            }

        replaced : Workout
        replaced =
            { workout | id = replaceId workout.id, blocks = replaceIn by blocks |> NonEmpty.fromList |> Maybe.withDefault workout.blocks }
    in
    workout.remix |> Maybe.map (\remix -> withRemix remix replaced) |> Maybe.withDefault replaced


{-| When you avoid the workout or an exercise it has, or no longer avoid something that Coach replaced. In the second case, a
workout that is not among the recommendations stays: you changed it yourself. A block that you start to avoid can be replaced.
-}
isAffected : { before : Chosen, after : Chosen, recommendations : List Workout } -> Workout -> Bool
isAffected { before, after, recommendations } workout =
    let
        isOnlyIn : List (Id what) -> List (Id what) -> Id what -> Bool
        isOnlyIn ids others id =
            List.member id ids && not (List.member id others)
    in
    isOnlyIn after.workouts before.workouts (WorkoutId.asSaved workout.id)
        || List.any (.id >> isOnlyIn after.exercises before.exercises) (Workout.exercises workout)
        || ((List.any (isOnlyIn before.exercises after.exercises) (WorkoutId.replacedIn workout.id)
                || List.any (BlockId.withoutSubstitutes >> isOnlyIn before.blocks after.blocks) (WorkoutId.replacedBlocksIn workout.id)
            )
                && List.any (.id >> (==) workout.id) recommendations
           )


{-| It leaves out what cannot be replaced any more, and then the id is another.
-}
replace : (ExerciseId -> Maybe Exercise) -> Workout -> List Replaced -> Workout
replace findExercise workout wanted =
    let
        changeFor : Replaced -> Block -> Maybe ( Replaced, ( Exercise, Change ) )
        changeFor replaced block =
            Prescription.exercises block.prescription
                |> ById.find replaced.exercise
                |> Maybe.andThen
                    (\exercise ->
                        Attempt.substitutesFor (List.singleton >> List.find ((==) replaced.substitute) >> Maybe.andThen findExercise) block exercise
                            |> List.head
                            |> Maybe.map (\change -> ( replaced, ( exercise, change ) ))
                    )

        found : List ( Replaced, ( Exercise, Change ) )
        found =
            List.filterMap (\replaced -> NonEmpty.toList workout.blocks |> List.drop replaced.block |> List.head |> Maybe.andThen (changeFor replaced)) wanted
    in
    if List.isEmpty found then
        workout

    else
        let
            changes : Changes
            changes =
                List.foldl (\( { block }, ( exercise, change ) ) -> Remix.set block exercise (Just change)) (Workout.changes workout) found

            original : Original
            original =
                Workout.original workout
        in
        { workout
            | id = WorkoutId.withSubstitutes (List.map Tuple.first found) workout.id
            , name = Remix.nameOf original changes (NonEmpty.toList workout.blocks)
            , remix = Just { original = original, changes = changes }
        }


find : { findExercise : ExerciseId -> Maybe Exercise, findBlock : BlockId -> Maybe Block, findWorkout : WorkoutId -> Maybe Workout } -> WorkoutId -> Maybe Workout
find { findExercise, findBlock, findWorkout } id =
    case WorkoutId.read id of
        WorkoutId.MadePossible made ->
            findWorkout made.workout
                |> Maybe.map (\workout -> List.foldl (\{ block, by } -> replaceBlock block (Maybe.andThen findBlock by)) (replace findExercise workout made.exercises) made.blocks)
                |> Maybe.andThen (List.singleton >> ById.find id)

        WorkoutId.WarmedUp _ ->
            Nothing

        WorkoutId.Composed _ ->
            Nothing

        WorkoutId.AsSaved ->
            Nothing
