module Route exposing (Route(..), fromUrl, hasSheet, toHref, toSheetHref)

import Url exposing (Url)


type Route
    = Today
    | Workouts
    | Workout String
    | Import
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

        Import ->
            "/import"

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


{-| The screen with its sheet open. It has an address of its own, so that Android's back button closes
the sheet and not the screen.
-}
toSheetHref : Route -> String
toSheetHref route =
    toHref route ++ "#" ++ sheet


hasSheet : Url -> Bool
hasSheet url =
    url.fragment == Just sheet


sheet : String
sheet =
    "sheet"


fromUrl : Url -> Route
fromUrl url =
    case url.path |> String.split "/" of
        [ "", "workouts" ] ->
            Workouts

        [ "", "workouts", id ] ->
            Workout id

        [ "", "import" ] ->
            Import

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
