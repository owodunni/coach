module Library.Page exposing (Effect(..), Model, Msg, init, showOnly, update, view, viewFilterSheet)

import Distinct
import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Exercises.EquipmentView as EquipmentView
import Exercises.Filter as Filter exposing (Among(..), Filter)
import Exercises.Zones as Zones exposing (Zone(..))
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Library.Entry as Entry exposing (Entry, Shown(..), Topic(..))
import Preferences.Preference as Preference exposing (Choosable, Preference(..), Preferences, WhenTakenBack(..))
import Preferences.PreferenceView as PreferenceView
import Route exposing (Route)
import UI.Button as Button
import UI.CheckList as CheckList
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import UI.SearchField as SearchField
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.Introduction as Introduction
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor


type alias Model =
    { search : String
    , shown : Shown
    , unfolded : List Group
    , rowsDrawn : Int
    }


type Msg
    = SearchTyped String
    | ShownChosen Shown
    | EndNeared
    | FilterOpened
    | FilterClosed
    | EquipmentChosen (List Equipment) Bool
    | NoEquipmentChosen Bool
    | PreferencePressed WhenTakenBack Choosable Preference
    | Cleared
    | GroupToggled Group


type Effect
    = NoEffect
    | OpenFilterSheet
    | CloseFilterSheet
    | TogglePreference WhenTakenBack Choosable Preference


init : Model
init =
    { search = "", shown = Matching Filter.init, unfolded = [], rowsDrawn = RowList.rowsAtOnce }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        SearchTyped text ->
            ( { model | search = text, rowsDrawn = RowList.rowsAtOnce }, NoEffect )

        ShownChosen shown ->
            ( show shown model, NoEffect )

        EndNeared ->
            ( { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }, NoEffect )

        FilterOpened ->
            ( model, OpenFilterSheet )

        FilterClosed ->
            ( model, CloseFilterSheet )

        EquipmentChosen items isChosen ->
            ( changeFilter (Equipment.choose items isChosen) model, NoEffect )

        NoEquipmentChosen isChosen ->
            ( changeFilter (\filter -> { filter | noEquipment = isChosen }) model, NoEffect )

        PreferencePressed whenTakenBack choosable preference ->
            ( model, TogglePreference whenTakenBack choosable preference )

        Cleared ->
            ( changeFilter (\filter -> { filter | equipment = [], noEquipment = False }) model, NoEffect )

        GroupToggled group ->
            ( { model | unfolded = Distinct.toggle group model.unfolded }, NoEffect )


showOnly : Among -> Model -> Model
showOnly among model =
    show (Matching { nothingChosen | among = among }) { model | search = "" }


nothingChosen : Filter
nothingChosen =
    Filter.init


changeFilter : (Filter -> Filter) -> Model -> Model
changeFilter change model =
    show (filterOf model |> change |> Matching) model


show : Shown -> Model -> Model
show shown model =
    { model | shown = shown, rowsDrawn = RowList.rowsAtOnce }


filterOf : Model -> Filter
filterOf { shown } =
    case shown of
        Matching filter ->
            filter

        Words ->
            Filter.init


view : Links Route -> { entries : List Entry, preferences : Preferences, isFilterOpen : Bool } -> Model -> Html Msg
view links { entries, preferences, isFilterOpen } model =
    Screen.viewWithSearch
        { title = LinkedText.viewTitle links (Word.definition Glossary.exercise) "Exercises"
        , search =
            [ SearchField.view { label = "Search " ++ (names model.shown).many, value = model.search, onInput = SearchTyped }
            , viewFilterButton { isOpen = isFilterOpen } model
            ]
        }
        [ viewChips model
        , viewIntroduction
        , Html.Lazy.lazy4 viewFound links entries preferences model
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewFound : Links Route -> List Entry -> Preferences -> Model -> Html Msg
viewFound links entries preferences model =
    case found entries preferences model of
        [] ->
            viewNothingFound preferences (found entries preferences { model | shown = Words }) model

        some ->
            let
                among : Maybe Preference
                among =
                    chosenAmong model

                toKey : Entry -> String
                toKey =
                    .route >> Route.toHref

                viewItem : WhenTakenBack -> Entry -> Html Msg
                viewItem whenTakenBack entry =
                    Html.Lazy.lazy3 viewEntry whenTakenBack (preferenceFor preferences entry) entry
            in
            RowList.long
                { drawn = model.rowsDrawn
                , onNearEnd = EndNeared
                , toKey = toKey
                , viewItem =
                    viewItem
                        (if among == Nothing then
                            Stays

                         else
                            Leaves
                        )
                }
                some
                |> PreferenceView.viewBelowFavourites links
                    { favourites = Preference.favouritesOnTop { search = model.search, among = among } (preferenceFor preferences) some
                    , viewFavourites = RowList.keyed { toKey = toKey, viewItem = viewItem Leaves }
                    , title = Just (countName model.shown (List.length some))
                    }


found : List Entry -> Preferences -> Model -> List Entry
found entries preferences { shown, search } =
    entries
        |> List.filter (Entry.isShown preferences shown)
        |> Entry.search search


viewNothingFound : Preferences -> List Entry -> Model -> Html Msg
viewNothingFound preferences words model =
    let
        count : String
        count =
            countName Words (List.length words)
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        [ Screen.message [ Html.text (explainNothingFound preferences model) ]
        , Optional.unless (String.trim model.search == "" || List.isEmpty words)
            (RowList.view [ RowList.button { title = count, detail = "Explained in the wiki", action = "Show", for = count, onPress = ShownChosen Words } ])
        ]


viewChips : Model -> Html Msg
viewChips model =
    let
        filter : Filter
        filter =
            filterOf model

        chip : String -> Maybe (Html Msg) -> Shown -> Choice.Chip Msg
        chip label icon shown =
            { label = label, icon = icon, chosen = model.shown == shown, onPress = ShownChosen shown }
    in
    Choice.viewChips
        { label = "Show"
        , chips =
            chip "All" Nothing (Matching { filter | among = Everything })
                :: PreferenceView.chips
                    { chosen = chosenAmong model
                    , onChoose = \preference -> ShownChosen (Matching { filter | among = Chosen preference })
                    }
                ++ List.map (\zone -> chip (Word.definition (WordFor.zone zone)).title (Just (zoneIcon zone)) (Matching { filter | among = InZone zone })) Zones.all
                ++ [ chip "Words" Nothing Words ]
        }


zoneIcon : Zone -> Html msg
zoneIcon zone =
    case zone of
        Thighs ->
            Icon.squatting

        Hips ->
            Icon.lifting

        LowerLegs ->
            Icon.running

        Push ->
            Icon.pressing

        Pull ->
            Icon.pullingUp

        Core ->
            Icon.planking


viewFilterButton : { isOpen : Bool } -> Model -> Html Msg
viewFilterButton { isOpen } model =
    Button.openerInRow
        { label = "Filters"
        , icon = Icon.filter
        , count = Filter.choiceCount (filterOf model)
        , isOpen = isOpen
        , onOpen = FilterOpened
        , onClose = FilterClosed
        }


viewFilterSheet : Sheet.Place -> Links Route -> List Entry -> Preferences -> Model -> Html Msg
viewFilterSheet place links entries preferences model =
    let
        filter : Filter
        filter =
            filterOf model
    in
    Sheet.view place
        { title = "Filters"
        , corner =
            Optional.unless (Filter.choiceCount filter == 0)
                (Button.quiet { label = "Clear", onPress = Cleared })
        , action =
            case List.length (found entries preferences model) of
                0 ->
                    Button.disabled (nothingFound model.shown)

                count ->
                    Button.primary { label = "Show " ++ countName model.shown count, onPress = FilterClosed }
        , onClose = FilterClosed
        }
        [ Choice.viewTitled (LinkedText.viewTitleOf links (Word.definition Glossary.equipment))
            (Html.div [ Attr.class "flex flex-col gap-2" ]
                (Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links "Shows the exercises that use any of what you choose.")
                    :: CheckList.single { name = "No equipment", isChecked = filter.noEquipment, onCheck = NoEquipmentChosen }
                    :: viewEquipment filter entries model
                )
            )
        ]


viewEquipment : Filter -> List Entry -> Model -> List (Html Msg)
viewEquipment filter entries { unfolded } =
    entries
        |> List.concatMap equipmentOf
        |> Distinct.byId
        |> List.sortBy .name
        |> EquipmentView.checkListGroups
            { unfolded = unfolded
            , isChecked = \item -> List.member item.id filter.equipment
            , star = always Nothing
            , onToggle = GroupToggled
            , onCheck = EquipmentChosen
            }
        |> List.map (List.singleton >> CheckList.view)


equipmentOf : Entry -> List Equipment
equipmentOf { topic } =
    case topic of
        Exercise { equipment } ->
            equipment

        Word ->
            []


countName : Shown -> Int -> String
countName shown count =
    if count == 1 then
        "1 " ++ (names shown).one

    else
        String.fromInt count ++ " " ++ (names shown).many


names : Shown -> { one : String, many : String }
names shown =
    case shown of
        Matching _ ->
            { one = "exercise", many = "exercises" }

        Words ->
            { one = "word", many = "words" }


viewIntroduction : Html msg
viewIntroduction =
    Html.div [ Attr.class "rounded-card bg-accent-soft" ]
        [ RowList.linkWithArrow
            { title = Introduction.title
            , detail = "From a whole workout down to one set"
            , href = Route.toHref Route.Wiki
            }
        ]


preferenceFor : Preferences -> Entry -> Maybe Preference
preferenceFor preferences entry =
    Entry.subject entry |> Maybe.andThen (\subject -> Preference.chosenFor subject preferences)


viewEntry : WhenTakenBack -> Maybe Preference -> Entry -> Html Msg
viewEntry whenTakenBack chosen { title, summary, topic, route } =
    let
        row : Html Msg
        row =
            RowList.shortLink { title = title, detail = summary, href = Route.toHref route }
    in
    case topic of
        Exercise exercise ->
            row |> RowList.withAction (PreferenceView.viewInRow { name = exercise.name, chosen = chosen, onToggle = PreferencePressed whenTakenBack { subject = Preference.forExercise exercise.id, name = exercise.name } })

        Word ->
            row


explainNothingFound : Preferences -> Model -> String
explainNothingFound preferences model =
    let
        explain : Preference -> Preference.Chosen -> String
        explain preference { exercises } =
            if List.isEmpty exercises then
                PreferenceView.explainNone { one = "exercise", article = "an" } preference

            else
                nothingFound model.shown
    in
    case chosenAmong model of
        Just Favourite ->
            explain Favourite (Preference.favourites preferences)

        Just Avoided ->
            explain Avoided (Preference.avoided preferences)

        Nothing ->
            nothingFound model.shown


chosenAmong : Model -> Maybe Preference
chosenAmong { shown } =
    case shown of
        Matching { among } ->
            case among of
                Chosen preference ->
                    Just preference

                Everything ->
                    Nothing

                InZone _ ->
                    Nothing

        Words ->
            Nothing


nothingFound : Shown -> String
nothingFound shown =
    "No " ++ (names shown).one ++ " matches."
