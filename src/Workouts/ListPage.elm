module Workouts.ListPage exposing (Effect(..), Model, Msg, found, init, update, view)

import Exercises.Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Id
import Library.Own as Own
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import UI.Button as Button
import UI.Icon as Icon
import UI.RowList as RowList
import UI.Screen as Screen
import UI.SearchField as SearchField
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Listed as Listed exposing (Listed)
import Workouts.Workout as Workout exposing (Workout)


type alias Model =
    { search : String, rowsDrawn : Int }


type Msg
    = SearchTyped String
    | PickPressed (NonEmpty Workout)
    | ShowAllPressed
    | EndNeared


type Effect
    = NoEffect
    | OpenOneOf (NonEmpty Workout)
    | ClearFilter


init : Model
init =
    { search = "", rowsDrawn = RowList.rowsAtOnce }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        SearchTyped text ->
            ( { model | search = text, rowsDrawn = RowList.rowsAtOnce }, NoEffect )

        PickPressed workouts ->
            ( model, OpenOneOf workouts )

        ShowAllPressed ->
            ( model, ClearFilter )

        EndNeared ->
            ( { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }, NoEffect )


found : Maybe Filter -> List Listed -> Model -> List Listed
found filter workouts { search } =
    let
        fits : Listed -> Bool
        fits { workout } =
            filter |> Maybe.map (\chosen -> Filter.matches chosen workout) |> Maybe.withDefault True
    in
    Listed.matches search workouts |> List.filter fits


view : Links Route -> { equipment : List Equipment, filter : Maybe Filter, workouts : List Listed, viewFilters : Html msg, toMsg : Msg -> msg } -> Model -> Html msg
view links { equipment, filter, workouts, viewFilters, toMsg } model =
    Screen.viewWithSearch
        { title = LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts"
        , search =
            [ SearchField.view { label = "Search workouts and exercises", value = model.search, onInput = SearchTyped >> toMsg }
            , viewFilters
            ]
        }
        [ if String.trim model.search == "" then
            RowList.view [ RowList.linkWithArrow { title = "All blocks", detail = "What workouts are made of", href = Route.toHref Route.Blocks } ]

          else
            Html.text ""
        , Html.Lazy.lazy5 viewFound links equipment filter workouts model |> Html.map toMsg
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewFound : Links Route -> List Equipment -> Maybe Filter -> List Listed -> Model -> Html Msg
viewFound links equipment filter workouts model =
    let
        shown : List Listed
        shown =
            found filter workouts model
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        [ viewSummary links equipment filter (List.map .workout shown)
        , if List.isEmpty shown then
            Screen.message (LinkedText.view links (nothingFound filter model))

          else
            RowList.long { drawn = model.rowsDrawn, onNearEnd = EndNeared, toKey = .workout >> .id >> Id.toString, viewItem = viewRow } shown
        ]


viewRow : Listed -> Html msg
viewRow { workout } =
    RowList.link { title = workout.name, detail = Own.describeWorkout workout, href = Route.toHref (Route.Workout workout.id) }


viewSummary : Links Route -> List Equipment -> Maybe Filter -> List Workout -> Html Msg
viewSummary links equipment filter shown =
    let
        count : String
        count =
            Workout.countName (List.length shown)
    in
    Html.div [ Attr.class "-mr-2 flex min-h-11 items-center gap-1" ]
        [ Html.p [ Attr.class "min-w-0 flex-1 text-detail text-ink-soft" ]
            (case filter of
                Nothing ->
                    [ Html.text count ]

                Just chosen ->
                    LinkedText.view links (count ++ " · " ++ Filter.describe equipment chosen)
            )
        , if filter == Nothing then
            Html.text ""

          else
            Button.quiet { label = "Show all", onPress = ShowAllPressed }
        , case shown of
            first :: others ->
                Button.icon { label = "Pick one for me", icon = Icon.shuffle, onPress = PickPressed ( first, others ) }

            [] ->
                Html.text ""
        ]


nothingFound : Maybe Filter -> Model -> String
nothingFound filter { search } =
    if String.trim search == "" then
        Filter.nothingFits

    else if filter == Nothing then
        "No workout matches your search."

    else
        "No workout matches both your search and your filter."
