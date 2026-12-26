module Route exposing (Route(..), fromUrl, toHref)

import Url exposing (Url)


type Route
    = Today
    | Workouts
    | Workout String
    | WorkoutExercise { workout : String, blockNumber : Int, exercise : String }
    | Blocks
    | Block String
    | Library
    | Exercise String
    | Timer
    | Wiki
    | Article String
    | Clock
    | Settings


toHref : Route -> String
toHref route =
    case route of
        Today ->
            "/"

        Workouts ->
            "/workouts"

        Workout id ->
            "/workouts/" ++ id

        WorkoutExercise { workout, blockNumber, exercise } ->
            String.join "/" [ "/workouts", workout, String.fromInt blockNumber, exercise ]

        Blocks ->
            "/blocks"

        Block id ->
            "/blocks/" ++ id

        Library ->
            "/library"

        Exercise id ->
            "/exercises/" ++ id

        Timer ->
            "/timer"

        Wiki ->
            "/wiki"

        Article id ->
            "/wiki/" ++ id

        Clock ->
            "/clock"

        Settings ->
            "/settings"


fromUrl : Url -> Route
fromUrl url =
    case url.path |> String.split "/" of
        [ "", "workouts" ] ->
            Workouts

        [ "", "workouts", id ] ->
            Workout id

        [ "", "workouts", workout, blockNumber, exercise ] ->
            String.toInt blockNumber
                |> Maybe.map (\number -> WorkoutExercise { workout = workout, blockNumber = number, exercise = exercise })
                |> Maybe.withDefault (Workout workout)

        [ "", "blocks" ] ->
            Blocks

        [ "", "blocks", id ] ->
            Block id

        [ "", "library" ] ->
            Library

        [ "", "exercises" ] ->
            Library

        [ "", "exercises", id ] ->
            Exercise id

        [ "", "timer" ] ->
            Timer

        [ "", "wiki" ] ->
            Wiki

        [ "", "wiki", id ] ->
            Article id

        [ "", "clock" ] ->
            Clock

        [ "", "settings" ] ->
            Settings

        _ ->
            Today
