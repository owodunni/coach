module Workouts.WithoutAvoided exposing (find, isAffected, replaceBlocks, substitute)

{-| A workout of today with what Coach put in the place of the exercises and the blocks you avoid. It is not saved: its id
says what it is made of.
-}

import ById
import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
import Id exposing (BlockId, ExerciseId, Id, WorkoutId)
import List.Extra as List
import Named
import NonEmpty
import Preferences.Preference exposing (Chosen)
import Workouts.Attempt as Attempt exposing (Attempt, Change)
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockId as BlockId
import Workouts.Prescription as Prescription
import Workouts.Remix as Remix
import Workouts.Set as Set exposing (Possible)
import Workouts.WarmedUp as WarmedUp exposing (Shelf)
import Workouts.Workout as Workout exposing (Changes, Original, Remix, Workout)
import Workouts.WorkoutId as WorkoutId exposing (Replaced)


type alias Replacement =
    { block : Int, exercise : Exercise, change : Change, substitute : Exercise }


{-| It leaves what has no substitute, such as in a video. Strength is about its exercise and its load, and a substitute would lose both.
-}
substitute : List Exercise -> Possible -> Workout -> Workout
substitute exercises possible =
    let
        isAvoided : Exercise -> Bool
        isAvoided { id } =
            List.member id possible.avoided

        -- Looking up a substitute in all the exercises is slow.
        substitutes : List Exercise
        substitutes =
            List.filter isAvoided exercises |> List.concatMap (Exercise.substitutes exercises) |> List.map Tuple.second |> List.filter (Set.isPossible possible)

        replacementsIn : Workout -> Int -> Block -> List Replacement
        replacementsIn workout number block =
            if block.kind == Main Strength || not (List.any isAvoided (Prescription.exercises block.prescription)) then
                []

            else
                let
                    attempt : Attempt
                    attempt =
                        attemptAt number workout block

                    toDo : List ExerciseId
                    toDo =
                        Prescription.exercises (Attempt.prescriptionToDo attempt) |> List.map .id
                in
                Attempt.changeableExercises substitutes attempt
                    |> List.filter (\( exercise, _ ) -> isAvoided exercise && List.member exercise.id toDo)
                    |> List.foldl (offersFor number >> addFirst toDo) []
    in
    \workout ->
        NonEmpty.indexedMap (replacementsIn workout) workout.blocks |> NonEmpty.toList |> List.concat |> replace workout


{-| Of what is not in the block yet.
-}
addFirst : List ExerciseId -> List Replacement -> List Replacement -> List Replacement
addFirst toDo offers chosen =
    offers
        |> List.find (\offer -> not (List.member offer.substitute.id (toDo ++ List.map (.substitute >> .id) chosen)))
        |> Maybe.map (\offer -> chosen ++ [ offer ])
        |> Maybe.withDefault chosen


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
        replacementFor block { blocks } =
            if block.kind == WarmUp then
                Nothing

            else
                let
                    others : List Block
                    others =
                        NonEmpty.toList blocks |> List.filter (.id >> (/=) block.id)

                    offered : List Block
                    offered =
                        List.filter (\offer -> not (List.any (.id >> (==) offer.id) others)) shelf.blocks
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


attemptAt : Int -> Workout -> Block -> Attempt
attemptAt number workout =
    Attempt.start (always Nothing) (Workout.changesIn number workout)


offersFor : Int -> ( Exercise, List Change ) -> List Replacement
offersFor number ( exercise, offered ) =
    offered |> List.filterMap (\change -> Attempt.substituteIn change |> Maybe.map (Replacement number exercise change))


replace : Workout -> List Replacement -> Workout
replace workout replacements =
    if List.isEmpty replacements then
        workout

    else
        let
            changes : Changes
            changes =
                List.foldl (\{ block, exercise, change } -> Remix.set block exercise (Just change)) (Workout.changes workout) replacements

            original : Original
            original =
                Workout.original workout
        in
        { workout
            | id = WorkoutId.withSubstitutes (List.map toReplaced replacements) workout.id
            , name = Remix.nameOf original changes (NonEmpty.toList workout.blocks)
            , remix = Just { original = original, changes = changes }
        }


toReplaced : Replacement -> Replaced
toReplaced replacement =
    { block = replacement.block, exercise = replacement.exercise.id, substitute = replacement.substitute.id }


find : { exercises : List Exercise, findBlock : BlockId -> Maybe Block, findWorkout : WorkoutId -> Maybe Workout } -> WorkoutId -> Maybe Workout
find { exercises, findBlock, findWorkout } id =
    case WorkoutId.read id of
        WorkoutId.WithoutAvoided made ->
            let
                putBack : Workout -> Workout
                putBack found =
                    NonEmpty.indexedMap (\number -> attemptAt number found >> Attempt.changeableExercises exercises >> List.concatMap (offersFor number)) found.blocks
                        |> NonEmpty.toList
                        |> List.concat
                        |> List.filter (\replacement -> List.member (toReplaced replacement) made.exercises)
                        |> replace found
            in
            findWorkout made.workout
                |> Maybe.map (\workout -> List.foldl (\{ block, by } -> replaceBlock block (Maybe.andThen findBlock by)) (putBack workout) made.blocks)
                |> Maybe.andThen (List.singleton >> ById.find id)

        WorkoutId.WarmedUp _ ->
            Nothing

        WorkoutId.Composed _ ->
            Nothing

        WorkoutId.AsSaved ->
            Nothing
