module Route exposing (Route(..), fromUrl, toHref)

{-| The screens, as addresses. They live in the URL so that Android's back
button works, and after the `#` because the app has no server to answer paths.
-}

import Url exposing (Url)


type Route
    = Today
    | Workouts
    | Workout String
    | Import
    | Exercises
    | Exercise String
    | Timer
    | Clock


toHref : Route -> String
toHref route =
    case route of
        Today ->
            "#/"

        Workouts ->
            "#/workouts"

        Workout id ->
            "#/workouts/" ++ id

        Import ->
            "#/import"

        Exercises ->
            "#/exercises"

        Exercise id ->
            "#/exercises/" ++ id

        Timer ->
            "#/timer"

        Clock ->
            "#/clock"


fromUrl : Url -> Route
fromUrl url =
    case url.fragment |> Maybe.withDefault "" |> String.split "/" of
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

        [ "", "clock" ] ->
            Clock

        _ ->
            Today
