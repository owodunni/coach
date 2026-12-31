module Library.Page exposing (Effect(..), Model, Msg, init, showOnly, update, view, viewFilterSheet)

import Distinct
import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Exercises.EquipmentView as EquipmentView
import Exercises.Filter as Filter exposing (Among, Filter)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Library.Entry as Entry exposing (Entry, Shown(..), Topic(..))
import Library.EntryList as EntryList
import Preferences.Preference as Preference exposing (Choosable, Preference, Preferences, WhenTakenBack(..))
import Preferences.PreferenceView as PreferenceView
import Route exposing (Route)
import UI.Button as Button
import UI.CheckList as CheckList
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.Introduction as Introduction
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


type alias Model =
    { list : EntryList.Model
    , unfolded : List Group
    }


type Msg
    = ListMsg EntryList.Msg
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
    { list = EntryList.init, unfolded = [] }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        ListMsg listMsg ->
            ( { model | list = EntryList.update listMsg model.list }, NoEffect )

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
    { model | list = EntryList.show (Matching { nothingChosen | among = among }) EntryList.init }


nothingChosen : Filter
nothingChosen =
    Filter.init


changeFilter : (Filter -> Filter) -> Model -> Model
changeFilter change model =
    { model | list = EntryList.show (EntryList.filterOf model.list |> change |> Matching) model.list }


view : Links Route -> { entries : List Entry, preferences : Preferences, isFilterOpen : Bool } -> Model -> Html Msg
view links { entries, preferences, isFilterOpen } model =
    Screen.viewWithSearch
        { title = LinkedText.viewTitle links (Word.definition Glossary.exercise) "Exercises"
        , search =
            [ EntryList.viewSearchField model.list |> Html.map ListMsg
            , viewFilterButton { isOpen = isFilterOpen } model
            ]
        }
        [ EntryList.viewChips { hasWords = True } model.list |> Html.map ListMsg
        , viewIntroduction
        , Html.Lazy.lazy4 viewFound links entries preferences model.list
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewFound : Links Route -> List Entry -> Preferences -> EntryList.Model -> Html Msg
viewFound links entries preferences list =
    case EntryList.found entries preferences list of
        [] ->
            viewNothingFound preferences (EntryList.found entries preferences { list | shown = Words }) list

        some ->
            let
                among : Maybe Preference
                among =
                    EntryList.chosenAmong list.shown

                viewItem : WhenTakenBack -> Entry -> Html Msg
                viewItem whenTakenBack entry =
                    Html.Lazy.lazy3 viewEntry whenTakenBack (preferenceFor preferences entry) entry
            in
            EntryList.viewRows
                { onNearEnd = ListMsg EntryList.EndNeared
                , viewEntry =
                    viewItem
                        (if among == Nothing then
                            Stays

                         else
                            Leaves
                        )
                }
                list
                some
                |> PreferenceView.viewBelowFavourites links
                    { favourites = Preference.favouritesOnTop { search = list.search, among = among } (preferenceFor preferences) some
                    , viewFavourites = RowList.keyed { toKey = .route >> Route.toHref, viewItem = viewItem Leaves }
                    , title = Just (EntryList.countName list.shown (List.length some))
                    }


viewNothingFound : Preferences -> List Entry -> EntryList.Model -> Html Msg
viewNothingFound preferences words list =
    let
        count : String
        count =
            EntryList.countName Words (List.length words)
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        [ Screen.message [ Html.text (EntryList.explainNothingFound { canAvoidHere = False } preferences list) ]
        , Optional.unless (String.trim list.search == "" || List.isEmpty words)
            (RowList.view [ RowList.button { title = count, detail = "Explained in the wiki", action = "Show", for = count, onPress = ListMsg (EntryList.ShownChosen Words) } ])
        ]


viewFilterButton : { isOpen : Bool } -> Model -> Html Msg
viewFilterButton { isOpen } model =
    Button.openerInRow
        { label = "Filters"
        , icon = Icon.filter
        , count = Filter.choiceCount (EntryList.filterOf model.list)
        , isOpen = isOpen
        , onOpen = FilterOpened
        , onClose = FilterClosed
        }


viewFilterSheet : Sheet.Place -> Links Route -> List Entry -> Preferences -> Model -> Html Msg
viewFilterSheet place links entries preferences model =
    let
        filter : Filter
        filter =
            EntryList.filterOf model.list
    in
    Sheet.view place
        { title = "Filters"
        , corner =
            Optional.unless (Filter.choiceCount filter == 0)
                (Button.quiet { label = "Clear", onPress = Cleared })
        , action =
            case List.length (EntryList.found entries preferences model.list) of
                0 ->
                    Button.disabled (EntryList.nothingFound model.list.shown)

                count ->
                    Button.primary { label = "Show " ++ EntryList.countName model.list.shown count, onPress = FilterClosed }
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
