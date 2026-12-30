module Workouts.WithoutAvoided exposing (find, isAffected, substitute)

{-| A workout of today with substitutes that Coach put in for the exercises you avoid. It is not saved: its id says what
it is made of.
-}

import ById
import Exercises.Exercise as Exercise exposing (Exercise)
import Id exposing (ExerciseId, WorkoutId)
import List.Extra as List
import NonEmpty
import Workouts.Attempt as Attempt exposing (Attempt, Change)
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockId as BlockId
import Workouts.Prescription as Prescription
import Workouts.Remix as Remix
import Workouts.Set as Set exposing (Possible)
import Workouts.Workout as Workout exposing (Changes, Original, Workout)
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


{-| When you avoid something it has, or no longer avoid what Coach put a substitute in for.
-}
isAffected : { before : List ExerciseId, after : List ExerciseId } -> Workout -> Bool
isAffected { before, after } workout =
    let
        isIn : List ExerciseId -> ExerciseId -> Bool
        isIn ids id =
            List.member id ids

        replacedInBlocks : List ExerciseId
        replacedInBlocks =
            NonEmpty.toList workout.blocks |> List.filterMap (.id >> BlockId.read) |> List.concatMap .replaced |> List.map .exercise
    in
    List.any (\{ id } -> isIn after id && not (isIn before id)) (Workout.exercises workout)
        || List.any (\id -> isIn before id && not (isIn after id)) (List.map .exercise (WorkoutId.replacedIn workout.id) ++ replacedInBlocks)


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


find : { exercises : List Exercise, findWorkout : WorkoutId -> Maybe Workout } -> WorkoutId -> Maybe Workout
find { exercises, findWorkout } id =
    case WorkoutId.read id of
        WorkoutId.WithSubstitutes { workout, replaced } ->
            let
                putBack : Workout -> Workout
                putBack found =
                    NonEmpty.indexedMap (\number -> attemptAt number found >> Attempt.changeableExercises exercises >> List.concatMap (offersFor number)) found.blocks
                        |> NonEmpty.toList
                        |> List.concat
                        |> List.filter (\replacement -> List.member (toReplaced replacement) replaced)
                        |> replace found
            in
            findWorkout workout |> Maybe.map putBack |> Maybe.andThen (List.singleton >> ById.find id)

        WorkoutId.WarmedUp _ ->
            Nothing

        WorkoutId.Composed _ ->
            Nothing

        WorkoutId.AsSaved ->
            Nothing
