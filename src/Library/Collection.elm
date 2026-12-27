module Library.Collection exposing (Collection, Items, blockUsers, exerciseUsers, findBlock, findExercise, findWorkout, known, withOwn, workoutFinder)

import ById
import Dict exposing (Dict)
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise as Exercise exposing (Exercise)
import NonEmpty
import Workouts.Block as Block exposing (Block)
import Workouts.Composer as Composer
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


{-| Everything, with what is retired.
-}
known : Collection -> Items
known { equipment, exercises, blocks, workouts, retired } =
    { equipment = equipment ++ retired.equipment
    , exercises = exercises ++ retired.exercises
    , blocks = blocks ++ retired.blocks
    , workouts = workouts ++ retired.workouts
    }


findExercise : String -> Collection -> Maybe Exercise
findExercise id =
    known >> .exercises >> ById.find id


findBlock : String -> Collection -> Maybe Block
findBlock id =
    known >> WithSubstitutes.find id


findWorkout : String -> Collection -> Maybe Workout
findWorkout id collection =
    case ById.find id (known collection).workouts of
        Just workout ->
            Just workout

        Nothing ->
            Composer.find id (known collection)


{-| For finding many: give it only the collection, and use what you get for each of them.
-}
workoutFinder : Collection -> (String -> Maybe Workout)
workoutFinder collection =
    let
        items : Items
        items =
            known collection

        workouts : Dict String Workout
        workouts =
            ById.toDict items.workouts
    in
    \id ->
        case Dict.get id workouts of
            Just workout ->
                Just workout

            Nothing ->
                Composer.find id items


{-| The names of what would be incomplete without the exercise. What has it as a substitute can do without.
-}
exerciseUsers : String -> Collection -> List String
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
blockUsers : String -> Collection -> List Workout
blockUsers id { workouts } =
    workouts
        |> List.filter (.blocks >> NonEmpty.toList >> List.any (WithSubstitutes.isOf id))
