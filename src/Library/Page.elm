module Library.Page exposing (Effect(..), Model, Msg, init, showAvoided, update, view, viewFilterSheet)

import Distinct
import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Exercises.EquipmentView as EquipmentView
import Exercises.Filter as Filter exposing (Filter)
import Exercises.Preference as Preference exposing (Preference(..), Preferences)
import Exercises.Zones as Zones exposing (Zone(..))
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Library.Entry as Entry exposing (Entry, Shown(..), Topic(..))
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
    | PreferenceToggled Preference
    | Cleared
    | GroupToggled Group


type Effect
    = NoEffect
    | OpenFilterSheet
    | CloseFilterSheet


init : Model
init =
    { search = "", shown = Entry.everything, unfolded = [], rowsDrawn = RowList.rowsAtOnce }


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

        PreferenceToggled preference ->
            ( changeFilter
                (\filter ->
                    { filter
                        | preference =
                            if filter.preference == Just preference then
                                Nothing

                            else
                                Just preference
                    }
                )
                model
            , NoEffect
            )

        Cleared ->
            ( changeFilter (\{ zone } -> { nothingChosen | zone = zone }) model, NoEffect )

        GroupToggled group ->
            ( { model | unfolded = Distinct.toggle group model.unfolded }, NoEffect )


nothingChosen : Filter
nothingChosen =
    Filter.init


showAvoided : Model -> Model
showAvoided model =
    show (Matching { nothingChosen | preference = Just Avoided }) { model | search = "" }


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
        { title = LinkedText.viewTitleOf links (Word.definition Glossary.library)
        , search =
            [ SearchField.view { label = "Search exercises and words", value = model.search, onInput = SearchTyped }
            , viewFilterButton { isOpen = isFilterOpen } model
            ]
        }
        [ viewChips model
        , Optional.when (String.trim model.search == "" && List.member model.shown [ Entry.everything, Words ])
            viewIntroduction
        , Html.Lazy.lazy3 viewFound entries preferences model
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewFound : List Entry -> Preferences -> Model -> Html Msg
viewFound entries preferences model =
    case found entries preferences model of
        [] ->
            Screen.message [ Html.text (nothingFound model.shown) ]

        some ->
            RowList.long
                { drawn = model.rowsDrawn
                , onNearEnd = EndNeared
                , toKey = .route >> Route.toHref
                , viewItem =
                    if model.shown == Entry.everything then
                        viewWithTopic

                    else
                        viewWithoutTopic
                }
                some


found : List Entry -> Preferences -> Model -> List Entry
found entries preferences { shown, search } =
    List.filter (Entry.isShown preferences shown) entries |> Entry.search search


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
            chip "All" Nothing (Matching { filter | zone = Nothing })
                :: List.map (\zone -> chip (Word.definition (WordFor.zone zone)).title (Just (zoneIcon zone)) (Matching { filter | zone = Just zone })) Zones.all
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
        [ Choice.view
            { title = LinkedText.viewTitleOf links (Word.definition Glossary.workoutOfTheDay)
            , options =
                Preference.all
                    |> List.map (\preference -> { label = preferenceName preference, chosen = filter.preference == Just preference, onPress = PreferenceToggled preference })
            }
        , Choice.viewTitled (LinkedText.viewTitleOf links (Word.definition Glossary.equipment))
            (Html.div [ Attr.class "flex flex-col gap-2" ]
                (Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links "Shows the exercises that use any of what you choose.")
                    :: CheckList.single { name = "No equipment", isChecked = filter.noEquipment, onCheck = NoEquipmentChosen }
                    :: viewEquipment filter entries model
                )
            )
        ]


preferenceName : Preference -> String
preferenceName preference =
    case preference of
        Favourite ->
            "Favourites"

        Avoided ->
            "Avoided"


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
    if shown == Entry.everything then
        { one = "exercise or word", many = "exercises and words" }

    else if shown == Words then
        { one = "word", many = "words" }

    else
        { one = "exercise", many = "exercises" }


viewIntroduction : Html msg
viewIntroduction =
    Html.div [ Attr.class "rounded-card bg-accent-soft" ]
        [ RowList.linkWithArrow
            { title = Introduction.title
            , detail = "From a whole workout down to one set"
            , href = Route.toHref Route.Wiki
            }
        ]


viewWithTopic : Entry -> Html msg
viewWithTopic entry =
    viewEntry (Just (topicName entry.topic)) entry


viewWithoutTopic : Entry -> Html msg
viewWithoutTopic =
    viewEntry Nothing


viewEntry : Maybe String -> Entry -> Html msg
viewEntry tag { title, summary, route } =
    RowList.shortLink { title = title, detail = summary, tag = tag, href = Route.toHref route }


topicName : Topic -> String
topicName topic =
    case topic of
        Exercise _ ->
            "Exercise"

        Word ->
            "Word"


nothingFound : Shown -> String
nothingFound shown =
    "No " ++ (names shown).one ++ " matches."
