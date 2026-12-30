module Library.Collection exposing (Collection, Items, blockUsers, exerciseUsers, findBlock, findExercise, findWorkout, known, withComposed, withOwn)

import ById
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise as Exercise exposing (Exercise)
import Id exposing (BlockId, ExerciseId, WorkoutId)
import NonEmpty
import Workouts.Block as Block exposing (Block)
import Workouts.Composer as Composer
import Workouts.MadePossible as MadePossible
import Workouts.WarmedUp as WarmedUp
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout as Workout exposing (Workout)


type alias Items =
    { equipment : List Equipment
    , exercises : List Exercise
    , blocks : List Block
    , workouts : List Workout
    }


{-| What is retired is for the exercises, blocks and workouts that still need it.
-}
type alias Collection =
    { equipment : List Equipment
    , exercises : List Exercise
    , blocks : List Block
    , workouts : List Workout
    , retired : Items
    }


withOwn : Items -> Collection -> Collection
withOwn own collection =
    { collection
        | equipment = own.equipment ++ collection.equipment
        , exercises = own.exercises ++ collection.exercises
        , blocks = own.blocks ++ collection.blocks
        , workouts = own.workouts ++ collection.workouts
    }


{-| One with a block that was retired later in the day stays today's workout, so it counts as retired too.
-}
withComposed : List WorkoutId -> Collection -> Collection
withComposed ids collection =
    let
        retired : Items
        retired =
            collection.retired

        offered : List Workout
        offered =
            List.filterMap (\id -> Composer.find id collection) ids

        missing : List WorkoutId
        missing =
            List.filter (\id -> ById.find id offered == Nothing) ids
    in
    { collection
        | workouts = offered ++ collection.workouts
        , retired = { retired | workouts = List.filterMap (\id -> Composer.find id (known collection)) missing ++ retired.workouts }
    }


{-| Everything, with what is retired.
-}
known : Collection -> Items
known { equipment, exercises, blocks, workouts, retired } =
    { equipment = equipment ++ retired.equipment
    , exercises = exercises ++ retired.exercises
    , blocks = blocks ++ retired.blocks
    , workouts = workouts ++ retired.workouts
    }


findExercise : ExerciseId -> Collection -> Maybe Exercise
findExercise id =
    known >> .exercises >> ById.find id


findBlock : BlockId -> Collection -> Maybe Block
findBlock id =
    known >> WithSubstitutes.find id


findWorkout : WorkoutId -> Collection -> Maybe Workout
findWorkout id collection =
    WarmedUp.find
        { findWorkout = \workoutId -> findWithoutWarmUp workoutId collection
        , findBlock = \blockId -> findBlock blockId collection
        }
        id


findWithoutWarmUp : WorkoutId -> Collection -> Maybe Workout
findWithoutWarmUp id collection =
    let
        items : Items
        items =
            known collection

        findUnchanged : WorkoutId -> Maybe Workout
        findUnchanged unchanged =
            case ById.find unchanged items.workouts of
                Just workout ->
                    Just workout

                Nothing ->
                    Composer.find unchanged items
    in
    case findUnchanged id of
        Just workout ->
            Just workout

        Nothing ->
            MadePossible.find { findExercise = \exerciseId -> ById.find exerciseId items.exercises, findBlock = \blockId -> WithSubstitutes.find blockId items, findWorkout = findUnchanged } id


{-| The names of what would be incomplete without the exercise. What has it as a substitute can do without.
-}
exerciseUsers : ExerciseId -> Collection -> List String
exerciseUsers id { exercises, blocks, workouts } =
    let
        isIt : Exercise -> Bool
        isIt exercise =
            exercise.id == id
    in
    (exercises |> List.filter (\exercise -> List.any isIt (Exercise.skills exercise)) |> List.map .name)
        ++ (blocks |> List.filter (Block.uses id) |> List.map .name)
        ++ (workouts |> List.filter (\workout -> workout.remix /= Nothing && List.any isIt (Workout.exercises workout)) |> List.map .name)


{-| The workouts that would be incomplete without the block.
-}
blockUsers : BlockId -> Collection -> List Workout
blockUsers id { workouts } =
    workouts
        |> List.filter (.blocks >> NonEmpty.toList >> List.any (WithSubstitutes.isOf id))
