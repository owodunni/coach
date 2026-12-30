module Library.Page exposing (Effect(..), Model, Msg, init, leave, showAvoided, update, view, viewFilterSheet)

import Distinct
import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Exercises.EquipmentView as EquipmentView
import Exercises.Filter as Filter exposing (Among(..), Filter)
import Exercises.Preference as Preference exposing (Preference(..), Preferences)
import Exercises.PreferenceView as PreferenceView
import Exercises.Zones as Zones exposing (Zone(..))
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Id exposing (ExerciseId)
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
    , justPressed : List ExerciseId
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
    | StarPressed ExerciseId
    | Cleared
    | GroupToggled Group


type Effect
    = NoEffect
    | OpenFilterSheet
    | CloseFilterSheet
    | ToggleFavourite ExerciseId


init : Model
init =
    { search = "", shown = Matching Filter.init, justPressed = [], unfolded = [], rowsDrawn = RowList.rowsAtOnce }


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

        StarPressed exercise ->
            ( { model | justPressed = exercise :: model.justPressed }, ToggleFavourite exercise )

        Cleared ->
            ( changeFilter (\filter -> { filter | equipment = [], noEquipment = False }) model, NoEffect )

        GroupToggled group ->
            ( { model | unfolded = Distinct.toggle group model.unfolded }, NoEffect )


showAvoided : Model -> Model
showAvoided model =
    show (Matching { nothingChosen | among = Chosen Avoided }) { model | search = "" }


nothingChosen : Filter
nothingChosen =
    Filter.init


{-| A star that you take away among your favourites leaves its row in place, so that you can put it back and nothing
moves under your finger. The row is gone when you come back.
-}
leave : Model -> Model
leave model =
    { model | justPressed = [] }


changeFilter : (Filter -> Filter) -> Model -> Model
changeFilter change model =
    show (filterOf model |> change |> Matching) model


show : Shown -> Model -> Model
show shown model =
    { model | shown = shown, justPressed = [], rowsDrawn = RowList.rowsAtOnce }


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
            [ SearchField.view { label = "Search " ++ (names model.shown).many, value = model.search, onInput = SearchTyped }
            , viewFilterButton { isOpen = isFilterOpen } model
            ]
        }
        [ viewChips model
        , viewIntroduction
        , Html.Lazy.lazy3 viewFound entries preferences model
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewFound : List Entry -> Preferences -> Model -> Html Msg
viewFound entries preferences model =
    case found entries preferences model of
        [] ->
            viewNothingFound preferences (found entries preferences { model | shown = Words }) model

        some ->
            RowList.long
                { drawn = model.rowsDrawn
                , onNearEnd = EndNeared
                , toKey = .route >> Route.toHref
                , viewItem = \entry -> Html.Lazy.lazy2 viewEntry (preferenceFor entry preferences) entry
                }
                some


found : List Entry -> Preferences -> Model -> List Entry
found entries preferences { shown, search, justPressed } =
    entries
        |> List.filter (\entry -> Entry.isShown preferences shown entry || List.any (Route.Exercise >> (==) entry.route) justPressed)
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
                :: chip "Favourites" (Just Icon.star) (Matching { filter | among = Chosen Favourite })
                :: chip "Avoided" (Just Icon.avoid) (Matching { filter | among = Chosen Avoided })
                :: List.map (\zone -> chip (Word.definition (WordFor.zone zone)).title (Just (zoneIcon zone)) (Matching { filter | among = InZone zone })) Zones.all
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


preferenceFor : Entry -> Preferences -> Maybe Preference
preferenceFor { route } preferences =
    Route.exerciseId route |> Maybe.andThen (\id -> Preference.chosenFor id preferences)


viewEntry : Maybe Preference -> Entry -> Html Msg
viewEntry chosen { title, summary, topic, route } =
    let
        row : Html Msg
        row =
            RowList.shortLink { title = title, detail = summary, href = Route.toHref route }
    in
    case topic of
        Exercise exercise ->
            row |> RowList.withAction (PreferenceView.viewInRow { chosen = chosen, onStar = StarPressed exercise.id } exercise)

        Word ->
            row


explainNothingFound : Preferences -> Model -> String
explainNothingFound preferences model =
    let
        among : Among
        among =
            (filterOf model).among
    in
    if among == Chosen Favourite && List.isEmpty (Preference.favourites preferences) then
        "You have no favourites yet: press the star of an exercise."

    else if among == Chosen Avoided && List.isEmpty (Preference.avoided preferences) then
        "You avoid no exercise yet: press the circle with a line through it on the page of one."

    else
        nothingFound model.shown


nothingFound : Shown -> String
nothingFound shown =
    "No " ++ (names shown).one ++ " matches."
