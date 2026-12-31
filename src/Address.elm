module Address exposing (Address, Beside(..), Move(..), Opened, Sheet(..), beside, close, explain, follow, fromUrl, front, map, only, openSheet, openedSheet, stepsBeside, stepsToScreen, toHref)

import List.Extra as List
import Preferences.Explanation as Explanation exposing (Explanation)
import Route exposing (Route)
import Url exposing (Url)


{-| The screen, and what is open beside it on a wide one. A narrow screen shows only what is in
front. All of it is in the address, so that Android's back button closes what you opened last.

The steps say how many times to go back until only the screen is left. They are in the address too,
because the browser does not tell where in its history it is.

An explanation lies over all of it, also on a wide screen.

-}
type alias Address =
    { screen : Route
    , opened : Maybe Opened
    , explanation : Maybe Explanation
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
    | ClockQuestion


{-| How to get to another address.
-}
type Move
    = Stay
    | Push Address
    | Replace Address
    | GoBack Int


only : Route -> Address
only screen =
    { screen = screen, opened = Nothing, explanation = Nothing }


beside : Address -> Maybe Beside
beside { opened } =
    Maybe.map .beside opened


stepsToScreen : Address -> Int
stepsToScreen address =
    if address.explanation == Nothing then
        stepsBeside address

    else
        stepsBeside address + 1


{-| Without the explanation that lies over it.
-}
stepsBeside : Address -> Int
stepsBeside { opened } =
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


{-| Going back from a page that a sheet led to leads to the screen, not to the sheet. A workout does not open beside the clock,
because it can start one: there is only one clock, and the next one takes its place.
-}
follow : { isWide : Bool } -> Route -> Address -> Move
follow context route =
    fromUnderExplanation (followFromUnder context route)


followFromUnder : { isWide : Bool } -> Route -> Address -> Move
followFromUnder { isWide } route address =
    if route == address.screen then
        closeAll address

    else if isWide && beside address == Just (Page route) then
        Stay

    else if isWide && opensBeside route && not (address.screen == Route.Clock && Route.isWorkout route) then
        open (Page route) address

    else if hasSheet address then
        Replace (only route)

    else
        Push (only route)


{-| What opens takes the place of the explanation, so that going back leads to what was under it.
-}
fromUnderExplanation : (Address -> Move) -> Address -> Move
fromUnderExplanation toMove address =
    if address.explanation == Nothing then
        toMove address

    else
        case toMove { address | explanation = Nothing } of
            Stay ->
                GoBack 1

            Push next ->
                Replace next

            Replace next ->
                Replace { next | opened = next.opened |> Maybe.map (\opened -> { opened | steps = opened.steps + 1 }) }

            GoBack steps ->
                GoBack (steps + 1)


explain : Explanation -> Address -> Move
explain explanation address =
    if address.explanation == Nothing then
        Push { address | explanation = Just explanation }

    else
        Stay


map : (Route -> Route) -> Address -> Address
map change ({ screen, opened } as address) =
    let
        changeBeside : Beside -> Beside
        changeBeside found =
            case found of
                Page route ->
                    Page (change route)

                SheetOfScreen sheet ->
                    SheetOfScreen sheet

                SheetOfPage route sheet ->
                    SheetOfPage (change route) sheet
    in
    { address | screen = change screen, opened = opened |> Maybe.map (\found -> { found | beside = changeBeside found.beside }) }


closeAll : Address -> Move
closeAll address =
    if address.opened == Nothing then
        Stay

    else
        GoBack (stepsToScreen address)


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

        Route.Profile ->
            True

        Route.Settings ->
            True

        Route.Equipment ->
            True

        Route.Today ->
            False

        Route.Workouts ->
            False

        Route.Library ->
            False

        Route.Timer ->
            False

        Route.Clock ->
            False

        Route.Introduction _ ->
            False


{-| The sheet belongs to one of the pages you see. On a wide screen both can have one.
-}
openSheet : Sheet -> Route -> Address -> Move
openSheet sheet route =
    fromUnderExplanation (openSheetFromUnder sheet route)


openSheetFromUnder : Sheet -> Route -> Address -> Move
openSheetFromUnder sheet route address =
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


{-| Closes only what lies on top: the sheet of a page beside the screen leaves that page open.
-}
close : Address -> Move
close address =
    if address.explanation == Nothing then
        closeUnderExplanation address

    else
        GoBack 1


closeUnderExplanation : Address -> Move
closeUnderExplanation address =
    case beside address of
        Just (SheetOfPage _ _) ->
            GoBack 1

        Just (SheetOfScreen _) ->
            closeAll address

        Just (Page _) ->
            closeAll address

        Nothing ->
            closeAll address


hasSheet : Address -> Bool
hasSheet address =
    openedSheet address /= Nothing


openedSheet : Address -> Maybe Sheet
openedSheet address =
    case beside address of
        Nothing ->
            Nothing

        Just (Page _) ->
            Nothing

        Just (SheetOfScreen sheet) ->
            Just sheet

        Just (SheetOfPage _ sheet) ->
            Just sheet


{-| Such as `/workouts#1+/exercises/burpee`, with the steps before what is open. An explanation comes before those.
-}
toHref : Address -> String
toHref { screen, opened, explanation } =
    let
        fragment : List String
        fragment =
            List.filterMap identity [ Maybe.map Explanation.mark explanation, Maybe.map openedMark opened ]
    in
    if List.isEmpty fragment then
        Route.toHref screen

    else
        Route.toHref screen ++ "#" ++ String.join "+" fragment


openedMark : Opened -> String
openedMark found =
    String.join "+"
        (String.fromInt found.steps
            :: (case found.beside of
                    Page route ->
                        [ Route.toHref route ]

                    SheetOfScreen sheet ->
                        [ "", sheetMark sheet ]

                    SheetOfPage route sheet ->
                        [ Route.toHref route, sheetMark sheet ]
               )
        )


sheetMark : Sheet -> String
sheetMark sheet =
    case sheet of
        FilterSheet ->
            "filter"

        ChangeSheet ->
            "change"

        ClockQuestion ->
            "clock"


toSheet : String -> Maybe Sheet
toSheet mark =
    [ FilterSheet, ChangeSheet, ClockQuestion ]
        |> List.find (\sheet -> sheetMark sheet == mark)


fromUrl : Url -> Address
fromUrl url =
    let
        fragment : List String
        fragment =
            url.fragment |> Maybe.map (String.split "+") |> Maybe.withDefault []

        explanation : Maybe Explanation
        explanation =
            List.head fragment |> Maybe.andThen Explanation.fromMark
    in
    { screen = Route.fromUrl url
    , opened =
        openedFrom url
            (if explanation == Nothing then
                fragment

             else
                List.drop 1 fragment
            )
    , explanation = explanation
    }


openedFrom : Url -> List String -> Maybe Opened
openedFrom url fragment =
    case fragment of
        steps :: found ->
            Maybe.map2 Opened (besideFrom url found) (String.toInt steps)

        [] ->
            Nothing


besideFrom : Url -> List String -> Maybe Beside
besideFrom url found =
    case found of
        [ path ] ->
            Just (Page (Route.fromUrl { url | path = path }))

        [ "", mark ] ->
            toSheet mark |> Maybe.map SheetOfScreen

        [ path, mark ] ->
            toSheet mark |> Maybe.map (SheetOfPage (Route.fromUrl { url | path = path }))

        _ ->
            Nothing
