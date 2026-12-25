module Route exposing (Route(..), Sheet(..), fromUrl, sheetOf, toHref, toSheetHref)

import Url exposing (Url)


type Route
    = Today
    | Workouts
    | Workout String
    | WorkoutExercise { workout : String, blockNumber : Int, exercise : String }
    | NewWorkout
    | EditWorkout String
    | Blocks
    | Block String
    | NewBlock
    | EditBlock String
    | Library
    | Exercise String
    | NewExercise
    | EditExercise String
    | Timer
    | Wiki
    | Article String
    | Clock
    | Settings


{-| What can come up over a screen. Today has both.
-}
type Sheet
    = FilterSheet
    | ChangeSheet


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

        NewWorkout ->
            "/workouts/new"

        EditWorkout id ->
            "/workouts/" ++ id ++ "/edit"

        Blocks ->
            "/blocks"

        Block id ->
            "/blocks/" ++ id

        NewBlock ->
            "/blocks/new"

        EditBlock id ->
            "/blocks/" ++ id ++ "/edit"

        Library ->
            "/library"

        Exercise id ->
            "/exercises/" ++ id

        NewExercise ->
            "/exercises/new"

        EditExercise id ->
            "/exercises/" ++ id ++ "/edit"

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


{-| The screen with a sheet open. It has an address of its own, so that Android's back button closes
the sheet and not the screen.
-}
toSheetHref : Sheet -> Route -> String
toSheetHref sheet route =
    toHref route ++ "#" ++ sheetId sheet


sheetOf : Url -> Maybe Sheet
sheetOf url =
    [ FilterSheet, ChangeSheet ]
        |> List.filter (\sheet -> url.fragment == Just (sheetId sheet))
        |> List.head


sheetId : Sheet -> String
sheetId sheet =
    case sheet of
        FilterSheet ->
            "filter"

        ChangeSheet ->
            "change"


fromUrl : Url -> Route
fromUrl url =
    case url.path |> String.split "/" of
        [ "", "workouts" ] ->
            Workouts

        [ "", "workouts", "new" ] ->
            NewWorkout

        [ "", "workouts", id, "edit" ] ->
            EditWorkout id

        [ "", "workouts", id ] ->
            Workout id

        [ "", "workouts", workout, blockNumber, exercise ] ->
            String.toInt blockNumber
                |> Maybe.map (\number -> WorkoutExercise { workout = workout, blockNumber = number, exercise = exercise })
                |> Maybe.withDefault (Workout workout)

        [ "", "blocks" ] ->
            Blocks

        [ "", "blocks", "new" ] ->
            NewBlock

        [ "", "blocks", id, "edit" ] ->
            EditBlock id

        [ "", "blocks", id ] ->
            Block id

        [ "", "library" ] ->
            Library

        [ "", "exercises" ] ->
            Library

        [ "", "exercises", "new" ] ->
            NewExercise

        [ "", "exercises", id, "edit" ] ->
            EditExercise id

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
