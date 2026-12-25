module Workouts.ListPage exposing (Effect(..), Model, Msg, found, init, update, view)

import Exercises.Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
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
import Workouts.Search as Search
import Workouts.Workout as Workout exposing (Workout)


type alias Model =
    { search : String }


type Msg
    = SearchTyped String
    | PickPressed (NonEmpty Workout)
    | ShowAllPressed


type Effect
    = NoEffect
    | OpenOneOf (NonEmpty Workout)
    | ClearFilter


init : Model
init =
    { search = "" }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        SearchTyped text ->
            ( { model | search = text }, NoEffect )

        PickPressed workouts ->
            ( model, OpenOneOf workouts )

        ShowAllPressed ->
            ( model, ClearFilter )


found : Maybe Filter -> List Workout -> Model -> List Workout
found filter workouts { search } =
    workouts
        |> List.filter (\workout -> filter |> Maybe.map (\chosen -> Filter.matches chosen workout) |> Maybe.withDefault True)
        |> List.filter (Search.matches search)


view : Links Route -> List Equipment -> Maybe Filter -> List Workout -> Model -> Html Msg
view links equipment filter workouts model =
    let
        shown : List Workout
        shown =
            found filter workouts model
    in
    Screen.view
        (LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts")
        [ Html.div [ Attr.class "flex gap-2" ]
            [ SearchField.view { label = "Search workouts and exercises", value = model.search, onInput = SearchTyped }
            , Button.secondaryIconLink { label = "New workout", icon = Icon.plus, href = Route.toHref Route.NewWorkout }
            ]
        , if String.trim model.search == "" then
            RowList.links [ { title = "All blocks", detail = "What workouts are made of", href = Route.toHref Route.Blocks } ]

          else
            Html.text ""
        , viewSummary links equipment filter shown
        , if List.isEmpty shown then
            Screen.message (LinkedText.view links (nothingFound filter model))

          else
            shown
                |> List.map (\workout -> { title = workout.name, detail = Own.sayWhenOwn workout (Workout.describeWithNeeds workout), href = Route.toHref (Route.Workout workout.id) })
                |> RowList.links
        ]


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
