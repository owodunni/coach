module Library.Page exposing (Effect(..), Model, Msg, init, update, view, viewFilterButton, viewFilterSheet)

import Distinct
import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Exercises.Filter as Filter exposing (Filter)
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
    | EquipmentCleared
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

        EquipmentCleared ->
            ( changeFilter (\filter -> { filter | equipment = [], noEquipment = False }) model, NoEffect )

        GroupToggled group ->
            ( { model | unfolded = Equipment.toggleGroup group model.unfolded }, NoEffect )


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


view : Links Route -> List Entry -> Model -> Html Msg
view links entries model =
    Screen.view (LinkedText.viewTitle links (Word.definition Glossary.library) "Library")
        [ SearchField.view { label = "Search exercises and words", value = model.search, onInput = SearchTyped }
        , viewChips model
        , if String.trim model.search == "" && List.member model.shown [ Entry.everything, Words ] then
            viewIntroduction

          else
            Html.text ""
        , Html.Lazy.lazy2 viewFound entries model
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewFound : List Entry -> Model -> Html Msg
viewFound entries model =
    case found entries model of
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


found : List Entry -> Model -> List Entry
found entries { shown, search } =
    List.filter (Entry.isShown shown) entries |> Entry.search search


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
    Button.opener
        { label = "Filters"
        , icon = Icon.filter
        , count = Filter.equipmentCount (filterOf model)
        , isOpen = isOpen
        , onPress =
            if isOpen then
                FilterClosed

            else
                FilterOpened
        }


viewFilterSheet : Sheet.Place -> Links Route -> List Entry -> Model -> Html Msg
viewFilterSheet place links entries model =
    let
        filter : Filter
        filter =
            filterOf model
    in
    Sheet.view place
        { title = "Filters"
        , corner =
            if Filter.equipmentCount filter == 0 then
                Html.text ""

            else
                Button.quiet { label = "Clear", onPress = EquipmentCleared }
        , action =
            case List.length (found entries model) of
                0 ->
                    Button.disabled (nothingFound model.shown)

                count ->
                    Button.primary { label = "Show " ++ countName model.shown count, onPress = FilterClosed }
        , onClose = FilterClosed
        }
        [ Choice.viewTitled (LinkedText.viewTitle links (Word.definition Glossary.equipment) "Equipment")
            (Html.div [ Attr.class "flex flex-col gap-2" ]
                (Html.p [ Attr.class "text-detail text-ink-soft" ] [ Html.text "Shows the exercises that use any of what you choose." ]
                    :: CheckList.single { name = "No equipment", isChecked = filter.noEquipment, onCheck = NoEquipmentChosen }
                    :: List.map (viewGroup (entries |> List.concatMap equipmentOf |> Distinct.byId) filter model) Equipment.groups
                )
            )
        ]


equipmentOf : Entry -> List Equipment
equipmentOf { topic } =
    case topic of
        Exercise { equipment } ->
            equipment

        Word ->
            []


viewGroup : List Equipment -> Filter -> Model -> Group -> Html Msg
viewGroup used filter { unfolded } group =
    case used |> List.filter (\item -> item.group == group) |> List.sortBy .name of
        [] ->
            Html.text ""

        items ->
            CheckList.view
                { title = Equipment.groupName group
                , isUnfolded = List.member group unfolded
                , onToggle = GroupToggled group
                , onCheckAll = EquipmentChosen items
                }
                (List.map
                    (\item ->
                        { name = item.name
                        , isChecked = List.member item.id filter.equipment
                        , onCheck = EquipmentChosen [ item ]
                        , star = Nothing
                        }
                    )
                    items
                )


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
