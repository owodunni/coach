module Address exposing (Address, Beside(..), Move(..), Opened, Sheet(..), beside, close, follow, fromUrl, front, only, openSheet, stepsToScreen, toHref)

import Route exposing (Route)
import Url exposing (Url)


{-| The screen, and what is open beside it on a wide one. A narrow screen shows only what is in
front. All of it is in the address, so that Android's back button closes what you opened last.

The steps say how many times to go back until only the screen is left. They are in the address too,
because the browser does not tell where in its history it is.

-}
type alias Address =
    { screen : Route
    , opened : Maybe Opened
    }


type alias Opened =
    { beside : Beside, steps : Int }


type Beside
    = Page Route
    | SheetOfScreen Sheet
    | SheetOfPage Route Sheet


type Sheet
    = FilterSheet
    | ChangeSheet


{-| How to get to another address.
-}
type Move
    = Stay
    | Push Address
    | Replace Address
    | GoBack Int


only : Route -> Address
only screen =
    { screen = screen, opened = Nothing }


beside : Address -> Maybe Beside
beside { opened } =
    Maybe.map .beside opened


stepsToScreen : Address -> Int
stepsToScreen { opened } =
    opened |> Maybe.map .steps |> Maybe.withDefault 0


front : Address -> Route
front address =
    case beside address of
        Just (Page route) ->
            route

        Just (SheetOfPage route _) ->
            route

        Just (SheetOfScreen _) ->
            address.screen

        Nothing ->
            address.screen


{-| Going back from a page that a sheet led to leads to the screen, not to the sheet.
-}
follow : { isWide : Bool } -> Route -> Address -> Move
follow { isWide } route address =
    if isWide && route == address.screen then
        closeAll address

    else if isWide && beside address == Just (Page route) then
        Stay

    else if isWide && address.screen /= Route.Clock && opensBeside route then
        open (Page route) address

    else if hasSheet address then
        Replace (only route)

    else
        Push (only route)


closeAll : Address -> Move
closeAll address =
    if address.opened == Nothing then
        Stay

    else
        GoBack (stepsToScreen address)


{-| The tabs, the editors and the clock need the whole screen.
-}
opensBeside : Route -> Bool
opensBeside route =
    case route of
        Route.Workout _ ->
            True

        Route.WorkoutExercise _ ->
            True

        Route.Blocks ->
            True

        Route.Block _ ->
            True

        Route.Exercise _ ->
            True

        Route.Wiki ->
            True

        Route.Article _ ->
            True

        Route.Settings ->
            True

        Route.Today ->
            False

        Route.Workouts ->
            False

        Route.NewWorkout ->
            False

        Route.EditWorkout _ ->
            False

        Route.NewBlock ->
            False

        Route.EditBlock _ ->
            False

        Route.Library ->
            False

        Route.NewExercise ->
            False

        Route.EditExercise _ ->
            False

        Route.Timer ->
            False

        Route.Clock ->
            False


{-| The sheet belongs to one of the pages you see. On a wide screen both can have one.
-}
openSheet : Sheet -> Route -> Address -> Move
openSheet sheet route address =
    let
        opened : Beside
        opened =
            if route == address.screen then
                SheetOfScreen sheet

            else
                SheetOfPage route sheet
    in
    if beside address == Just opened then
        Stay

    else
        open opened address


open : Beside -> Address -> Move
open next address =
    if hasSheet address then
        Replace { address | opened = Just { beside = next, steps = stepsToScreen address } }

    else
        Push { address | opened = Just { beside = next, steps = stepsToScreen address + 1 } }


{-| The sheet of a page beside the screen leaves that page open.
-}
close : Address -> Move
close address =
    case beside address of
        Just (SheetOfPage _ _) ->
            GoBack 1

        _ ->
            closeAll address


hasSheet : Address -> Bool
hasSheet address =
    case beside address of
        Just (SheetOfScreen _) ->
            True

        Just (SheetOfPage _ _) ->
            True

        Just (Page _) ->
            False

        Nothing ->
            False


{-| Such as `/workouts#1/exercises/burpee`, with the steps before what is open.
-}
toHref : Address -> String
toHref { screen, opened } =
    case opened of
        Nothing ->
            Route.toHref screen

        Just found ->
            Route.toHref screen
                ++ "#"
                ++ String.fromInt found.steps
                ++ (case found.beside of
                        Page route ->
                            Route.toHref route

                        SheetOfScreen sheet ->
                            sheetMark sheet

                        SheetOfPage route sheet ->
                            Route.toHref route ++ sheetMark sheet
                   )


sheetMark : Sheet -> String
sheetMark sheet =
    case sheet of
        FilterSheet ->
            "+filter"

        ChangeSheet ->
            "+change"


toSheet : String -> Maybe Sheet
toSheet mark =
    [ FilterSheet, ChangeSheet ]
        |> List.filter (\sheet -> sheetMark sheet == mark)
        |> List.head


fromUrl : Url -> Address
fromUrl url =
    { screen = Route.fromUrl url
    , opened = url.fragment |> Maybe.andThen (openedFrom url)
    }


openedFrom : Url -> String -> Maybe Opened
openedFrom url fragment =
    let
        digits : String
        digits =
            String.foldl
                (\char ( taken, isDone ) ->
                    if isDone || not (Char.isDigit char) then
                        ( taken, True )

                    else
                        ( taken ++ String.fromChar char, False )
                )
                ( "", False )
                fragment
                |> Tuple.first

        rest : String
        rest =
            String.dropLeft (String.length digits) fragment

        path : String
        path =
            rest |> String.split "+" |> List.head |> Maybe.withDefault rest

        mark : String
        mark =
            String.dropLeft (String.length path) rest

        toRoute : String -> Route
        toRoute found =
            Route.fromUrl { url | path = found }
    in
    Maybe.map2 (\found steps -> { beside = found, steps = steps })
        (case toSheet mark of
            Just sheet ->
                if path == "" then
                    Just (SheetOfScreen sheet)

                else if String.startsWith "/" path then
                    Just (SheetOfPage (toRoute path) sheet)

                else
                    Nothing

            Nothing ->
                if String.startsWith "/" rest then
                    Just (Page (toRoute rest))

                else
                    Nothing
        )
        (String.toInt digits)
