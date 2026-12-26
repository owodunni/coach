module Library.Collection exposing (Collection, Items, blockUsers, brokenBy, exerciseUsers, findBlock, findExercise, findWorkout, known, withOwn)

import ById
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
findBlock id collection =
    [ WithSubstitutes.find id (known collection), ById.find id (List.concatMap changedBlocks collection.workouts) ]
        |> List.filterMap identity
        |> List.head


{-| The blocks that only this workout has.
-}
changedBlocks : Workout -> List Block
changedBlocks { blocks } =
    NonEmpty.toList blocks |> List.filter (.remixOf >> (/=) Nothing)


findWorkout : String -> Collection -> Maybe Workout
findWorkout id collection =
    [ ById.find id (known collection).workouts, Composer.find id (known collection) ]
        |> List.filterMap identity
        |> List.head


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
        ++ (workouts |> List.filter (\workout -> (workout.remix /= Nothing || not (List.isEmpty (changedBlocks workout))) && List.any isIt (Workout.exercises workout)) |> List.map .name)


{-| The workouts that would be incomplete without the block.
-}
blockUsers : String -> Collection -> List Workout
blockUsers id { workouts } =
    workouts
        |> List.filter (.blocks >> NonEmpty.toList >> List.any (WithSubstitutes.isOf id))


{-| The workouts that would not be one any more if the block became this: it can say another kind.
-}
brokenBy : Block -> Collection -> List Workout
brokenBy changed collection =
    let
        change : Block -> Block
        change block =
            if block.id == changed.id then
                changed

            else
                block
    in
    blockUsers changed.id collection
        |> List.filter (\{ blocks } -> NonEmpty.toList blocks |> List.map change |> Workout.arrange |> Result.toMaybe |> (==) Nothing)
