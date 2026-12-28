module Route exposing (Route(..), fromUrl, isWorkout, toHref)

import Id exposing (ArticleId, BlockId, ExerciseId, WorkoutId)
import Url exposing (Url)


type Route
    = Today
    | Workouts
    | Workout WorkoutId
    | WorkoutExercise { workout : WorkoutId, blockNumber : Int, exercise : ExerciseId }
    | Blocks
    | Block BlockId
    | Library
    | Exercise ExerciseId
    | Timer
    | Wiki
    | Article ArticleId
    | Clock
    | Settings
    | Equipment


toHref : Route -> String
toHref route =
    case route of
        Today ->
            "/"

        Workouts ->
            "/workouts"

        Workout id ->
            "/workouts/" ++ Id.toString id

        WorkoutExercise { workout, blockNumber, exercise } ->
            String.join "/" [ "/workouts", Id.toString workout, String.fromInt blockNumber, Id.toString exercise ]

        Blocks ->
            "/blocks"

        Block id ->
            "/blocks/" ++ Id.toString id

        Library ->
            "/library"

        Exercise id ->
            "/exercises/" ++ Id.toString id

        Timer ->
            "/timer"

        Wiki ->
            "/wiki"

        Article id ->
            "/wiki/" ++ Id.toString id

        Clock ->
            "/clock"

        Settings ->
            "/settings"

        Equipment ->
            "/equipment"


fromUrl : Url -> Route
fromUrl url =
    case url.path |> String.split "/" of
        [ "", "workouts" ] ->
            Workouts

        [ "", "workouts", id ] ->
            Workout (Id.fromString id)

        [ "", "workouts", workout, blockNumber, exercise ] ->
            String.toInt blockNumber
                |> Maybe.map (\number -> WorkoutExercise { workout = Id.fromString workout, blockNumber = number, exercise = Id.fromString exercise })
                |> Maybe.withDefault (Workout (Id.fromString workout))

        [ "", "blocks" ] ->
            Blocks

        [ "", "blocks", id ] ->
            Block (Id.fromString id)

        [ "", "library" ] ->
            Library

        [ "", "exercises" ] ->
            Library

        [ "", "exercises", id ] ->
            Exercise (Id.fromString id)

        [ "", "timer" ] ->
            Timer

        [ "", "wiki" ] ->
            Wiki

        [ "", "wiki", id ] ->
            Article (Id.fromString id)

        [ "", "clock" ] ->
            Clock

        [ "", "settings" ] ->
            Settings

        [ "", "equipment" ] ->
            Equipment

        _ ->
            Today


isWorkout : Route -> Bool
isWorkout route =
    case route of
        Today ->
            False

        Workouts ->
            False

        Workout _ ->
            True

        WorkoutExercise _ ->
            False

        Blocks ->
            False

        Block _ ->
            False

        Library ->
            False

        Exercise _ ->
            False

        Timer ->
            False

        Wiki ->
            False

        Article _ ->
            False

        Clock ->
            False

        Settings ->
            False

        Equipment ->
            False
