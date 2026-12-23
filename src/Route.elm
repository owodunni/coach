module Route exposing (Route(..), fromUrl, toHref)

import Url exposing (Url)


type Route
    = Today
    | Workouts
    | Workout String
    | Import
    | Exercises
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

        Import ->
            "/import"

        Exercises ->
            "/exercises"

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

        [ "", "import" ] ->
            Import

        [ "", "exercises" ] ->
            Exercises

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
