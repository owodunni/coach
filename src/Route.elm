module Route exposing (Item(..), Route(..), fromUrl, isIntroduction, isWorkout, item, toHref, workoutId)

import Id exposing (ArticleId, BlockId, ExerciseId, WorkoutId)
import Introduction.Step as Step exposing (Step)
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
    | Profile
    | Settings
    | Equipment
    | Introduction Step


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

        Profile ->
            "/profile"

        Settings ->
            "/settings"

        Equipment ->
            "/equipment"

        Introduction step ->
            "/introduction/" ++ Step.toId step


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

        [ "", "profile" ] ->
            Profile

        [ "", "settings" ] ->
            Settings

        [ "", "equipment" ] ->
            Equipment

        [ "", "introduction", step ] ->
            Step.fromId step |> Maybe.map Introduction |> Maybe.withDefault Today

        _ ->
            Today


isIntroduction : Route -> Bool
isIntroduction route =
    List.any (\step -> route == Introduction step) Step.all


isWorkout : Route -> Bool
isWorkout route =
    workoutId route /= Nothing


workoutId : Route -> Maybe WorkoutId
workoutId route =
    case item route of
        Just (AWorkout id) ->
            Just id

        Just (AnExerciseIn _) ->
            Nothing

        Just (ABlock _) ->
            Nothing

        Just (AnExercise _) ->
            Nothing

        Nothing ->
            Nothing


{-| What a screen is about, when that is one workout, block or exercise.
-}
type Item
    = AWorkout WorkoutId
    | AnExerciseIn { workout : WorkoutId, blockNumber : Int, exercise : ExerciseId }
    | ABlock BlockId
    | AnExercise ExerciseId


item : Route -> Maybe Item
item route =
    case route of
        Workout id ->
            Just (AWorkout id)

        WorkoutExercise place ->
            Just (AnExerciseIn place)

        Block id ->
            Just (ABlock id)

        Exercise id ->
            Just (AnExercise id)

        Today ->
            Nothing

        Workouts ->
            Nothing

        Blocks ->
            Nothing

        Library ->
            Nothing

        Timer ->
            Nothing

        Wiki ->
            Nothing

        Article _ ->
            Nothing

        Clock ->
            Nothing

        Profile ->
            Nothing

        Settings ->
            Nothing

        Equipment ->
            Nothing

        Introduction _ ->
            Nothing
