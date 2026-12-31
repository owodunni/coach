module Workouts.ListPage exposing (Effect(..), Model, Msg, Workouts, found, init, showAvoided, update, view)

import Exercises.Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Id
import Library.Own as Own
import NonEmpty exposing (NonEmpty)
import Preferences.Preference as Preference exposing (Choosable, Preference(..), Preferences, Subject, WhenTakenBack(..))
import Preferences.PreferenceView as PreferenceView
import Route exposing (Route)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Optional as Optional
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
import Workouts.WorkoutId as WorkoutId


type alias Model =
    { search : String, among : Maybe Preference, rowsDrawn : Int }


type Msg
    = SearchTyped String
    | PickPressed (NonEmpty Workout)
    | ShowAllPressed
    | AmongChosen (Maybe Preference)
    | PreferencePressed WhenTakenBack Choosable Preference
    | EndNeared


type Effect
    = NoEffect
    | OpenOneOf (NonEmpty Workout)
    | ClearFilter
    | TogglePreference WhenTakenBack Choosable Preference


init : Model
init =
    { search = "", among = Nothing, rowsDrawn = RowList.rowsAtOnce }


showAvoided : Model
showAvoided =
    { init | among = Just Avoided }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        SearchTyped text ->
            ( { model | search = text, rowsDrawn = RowList.rowsAtOnce }, NoEffect )

        PickPressed workouts ->
            ( model, OpenOneOf workouts )

        ShowAllPressed ->
            ( model, ClearFilter )

        AmongChosen among ->
            ( { model | among = among, rowsDrawn = RowList.rowsAtOnce }, NoEffect )

        PreferencePressed whenTakenBack choosable preference ->
            ( model, TogglePreference whenTakenBack choosable preference )

        EndNeared ->
            ( { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }, NoEffect )


{-| Those that fit the filter are kept apart, as finding their substitutes goes through the whole library.
-}
type alias Workouts =
    { all : List Listed, fitting : List Listed }


found : Preferences -> Workouts -> Model -> List Listed
found preferences { all, fitting } { search, among } =
    let
        isAmong : Listed -> Bool
        isAmong listed =
            among == Nothing || preferenceFor preferences listed == among
    in
    Listed.matches search
        (if among == Just Avoided then
            all

         else
            fitting
        )
        |> List.filter isAmong


{-| Not for what you avoid: Today leads there when nothing fits the filter, and then all of it has to be there.
-}
filterFor : Model -> Maybe Filter -> Maybe Filter
filterFor { among } filter =
    if among == Just Avoided then
        Nothing

    else
        filter


subjectOf : Listed -> Subject
subjectOf { workout } =
    Preference.forWorkout workout.id


preferenceFor : Preferences -> Listed -> Maybe Preference
preferenceFor preferences =
    subjectOf >> (\subject -> Preference.chosenFor subject preferences)


view : Links Route -> { equipment : List Equipment, filter : Maybe Filter, workouts : Workouts, preferences : Preferences, viewFilters : Html msg, toMsg : Msg -> msg } -> Model -> Html msg
view links { equipment, filter, workouts, preferences, viewFilters, toMsg } model =
    Screen.viewWithSearch
        { title = LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts"
        , search =
            [ SearchField.view { label = "Search workouts and exercises", value = model.search, onInput = SearchTyped >> toMsg }
            , Optional.unless (model.among == Just Avoided) viewFilters
            ]
        }
        [ Optional.when (String.trim model.search == "")
            (RowList.view [ RowList.linkWithArrow { title = "All blocks", detail = "What workouts are made of", href = Route.toHref Route.Blocks } ])
        , viewChips model |> Html.map toMsg
        , Html.Lazy.lazy6 viewFound links equipment (filterFor model filter) workouts preferences model |> Html.map toMsg
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewFound : Links Route -> List Equipment -> Maybe Filter -> Workouts -> Preferences -> Model -> Html Msg
viewFound links equipment filter workouts preferences model =
    let
        shown : List Listed
        shown =
            found preferences workouts model

        viewItem : WhenTakenBack -> Listed -> Html Msg
        viewItem whenTakenBack listed =
            Html.Lazy.lazy3 viewRow whenTakenBack (preferenceFor preferences listed) listed

        inList : Listed -> WhenTakenBack
        inList { workout } =
            -- A composed workout is only in the list for as long as it has its star.
            if model.among == Nothing && not (WorkoutId.isComposed workout.id) then
                Stays

            else
                Leaves
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        [ viewSummary links equipment filter (List.map .workout shown)
        , if List.isEmpty shown then
            Screen.message (LinkedText.view links (explainNothingFound preferences filter workouts.all model))

          else
            let
                toKey : Listed -> String
                toKey =
                    .workout >> .id >> Id.toString
            in
            RowList.long { drawn = model.rowsDrawn, onNearEnd = EndNeared, toKey = toKey, viewItem = \listed -> viewItem (inList listed) listed } shown
                |> PreferenceView.viewBelowFavourites links
                    { favourites = Preference.favouritesOnTop { search = model.search, among = model.among } (preferenceFor preferences) shown
                    , viewFavourites = RowList.keyed { toKey = toKey, viewItem = viewItem Leaves }
                    , title = Just "Workouts"
                    }
        ]


viewRow : WhenTakenBack -> Maybe Preference -> Listed -> Html Msg
viewRow whenTakenBack chosen ({ workout } as listed) =
    RowList.link { title = workout.name, detail = Own.describeWorkout workout, href = Route.toHref (Route.Workout workout.id) }
        |> RowList.withAction (PreferenceView.viewInRow { name = workout.name, chosen = chosen, onToggle = PreferencePressed whenTakenBack { subject = subjectOf listed, name = workout.name } })


viewChips : Model -> Html Msg
viewChips { among } =
    Choice.viewChips
        { label = "Show"
        , chips =
            { label = "All", icon = Nothing, chosen = among == Nothing, onPress = AmongChosen Nothing }
                :: PreferenceView.chips { chosen = among, onChoose = Just >> AmongChosen }
        }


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
        , Optional.unless (filter == Nothing)
            (Button.quiet { label = "Show all", onPress = ShowAllPressed })
        , case shown of
            first :: others ->
                Button.icon { label = "Pick one for me", icon = Icon.shuffle, onPress = PickPressed ( first, others ) }

            [] ->
                Html.text ""
        ]


explainNothingFound : Preferences -> Maybe Filter -> List Listed -> Model -> String
explainNothingFound preferences filter workouts model =
    case model.among of
        Just preference ->
            if List.any (preferenceFor preferences >> (==) (Just preference)) workouts then
                nothingFound filter model

            else
                PreferenceView.explainNone { one = "workout", article = "a", canAvoidHere = False } preference

        Nothing ->
            nothingFound filter model


nothingFound : Maybe Filter -> Model -> String
nothingFound filter { search } =
    if String.trim search == "" then
        Filter.nothingFits

    else if filter == Nothing then
        "No workout matches your search."

    else
        "No workout matches both your search and your filter."
