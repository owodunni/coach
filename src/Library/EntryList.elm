module Library.EntryList exposing (Model, Msg(..), chosenAmong, countName, explainNothingFound, filterOf, found, init, isWhole, nothingFound, show, update, viewChips, viewRows, viewSearchField)

{-| Finds exercises with a search and chips, wherever you choose from them.
-}

import Exercises.Filter as Filter exposing (Among(..), Filter)
import Exercises.Zones as Zones exposing (Zone(..))
import Html exposing (Html)
import Library.Entry as Entry exposing (Entry, Shown(..))
import Preferences.Preference as Preference exposing (Preference(..), Preferences)
import Preferences.PreferenceView as PreferenceView
import Route
import UI.Choice as Choice
import UI.Icon as Icon
import UI.RowList as RowList
import UI.SearchField as SearchField
import Wiki.Word as Word
import Wiki.WordFor as WordFor


type alias Model =
    { search : String
    , shown : Shown
    , rowsDrawn : Int
    }


type Msg
    = SearchTyped String
    | ShownChosen Shown
    | EndNeared


init : Model
init =
    { search = "", shown = Matching Filter.init, rowsDrawn = RowList.rowsAtOnce }


update : Msg -> Model -> Model
update msg model =
    case msg of
        SearchTyped text ->
            { model | search = text, rowsDrawn = RowList.rowsAtOnce }

        ShownChosen shown ->
            show shown model

        EndNeared ->
            { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }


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


found : List Entry -> Preferences -> Model -> List Entry
found entries preferences { shown, search } =
    entries
        |> List.filter (Entry.isShown preferences shown)
        |> Entry.search search


{-| Without a search or a chip.
-}
isWhole : Model -> Bool
isWhole { search, shown } =
    String.trim search == "" && shown == Matching Filter.init


viewSearchField : Model -> Html Msg
viewSearchField { search, shown } =
    SearchField.view { label = "Search " ++ (names shown).many, value = search, onInput = SearchTyped }


viewChips : { hasWords : Bool } -> Model -> Html Msg
viewChips { hasWords } model =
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
                    { chosen = chosenAmong model.shown
                    , onChoose = \preference -> ShownChosen (Matching { filter | among = Chosen preference })
                    }
                ++ List.map (\zone -> chip (Word.definition (WordFor.zone zone)).title (Just (zoneIcon zone)) (Matching { filter | among = InZone zone })) Zones.all
                ++ (if hasWords then
                        [ chip "Words" Nothing Words ]

                    else
                        []
                   )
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


viewRows : { onNearEnd : msg, viewEntry : Entry -> Html msg } -> Model -> List Entry -> Html msg
viewRows { onNearEnd, viewEntry } { rowsDrawn } =
    RowList.long { drawn = rowsDrawn, onNearEnd = onNearEnd, toKey = .route >> Route.toHref, viewItem = viewEntry }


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


explainNothingFound : { canAvoidHere : Bool } -> Preferences -> Model -> String
explainNothingFound { canAvoidHere } preferences model =
    let
        explain : Preference -> Preference.Chosen -> String
        explain preference { exercises } =
            if List.isEmpty exercises then
                PreferenceView.explainNone { one = "exercise", article = "an", canAvoidHere = canAvoidHere } preference

            else
                nothingFound model.shown
    in
    case chosenAmong model.shown of
        Just Favourite ->
            explain Favourite (Preference.favourites preferences)

        Just Avoided ->
            explain Avoided (Preference.avoided preferences)

        Nothing ->
            nothingFound model.shown


chosenAmong : Shown -> Maybe Preference
chosenAmong shown =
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
