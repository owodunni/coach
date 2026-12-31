module Blocks.ListPage exposing (Effect(..), Model, Msg, Shown, init, showAll, showAvoided, showOnly, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Id
import Library.Own as Own
import Preferences.Preference as Preference exposing (Choosable, Preference(..), Preferences, WhenTakenBack(..))
import Preferences.PreferenceView as PreferenceView
import Route exposing (Route)
import UI.Choice as Choice
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import UI.SearchField as SearchField
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block, Kind)
import Workouts.Prescription as Prescription
import Workouts.Workout exposing (Workout)


type alias Model =
    { search : String, shown : Shown, rowsDrawn : Int }


type Shown
    = Everything
    | Chosen Preference
    | OfKind Kind


type Msg
    = SearchTyped String
    | ShownChosen Shown
    | PreferencePressed WhenTakenBack Choosable Preference
    | EndNeared


type Effect
    = NoEffect
    | TogglePreference WhenTakenBack Choosable Preference


init : Model
init =
    { search = "", shown = Everything, rowsDrawn = RowList.rowsAtOnce }


showOnly : Kind -> Model
showOnly kind =
    { init | shown = OfKind kind }


showAvoided : Model
showAvoided =
    { init | shown = Chosen Avoided }


showAll : Model -> Model
showAll =
    show Everything


show : Shown -> Model -> Model
show shown model =
    { model | shown = shown, rowsDrawn = RowList.rowsAtOnce }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        SearchTyped text ->
            ( { model | search = text, rowsDrawn = RowList.rowsAtOnce }, NoEffect )

        ShownChosen shown ->
            ( show shown model, NoEffect )

        PreferencePressed whenTakenBack choosable preference ->
            ( model, TogglePreference whenTakenBack choosable preference )

        EndNeared ->
            ( { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }, NoEffect )


view : Links Route -> { today : Maybe Workout, blocks : List Block, preferences : Preferences } -> Model -> Html Msg
view links { today, blocks, preferences } model =
    Screen.viewWithSearch
        { title = LinkedText.viewTitle links (Word.definition Glossary.block) "Blocks"
        , search = [ SearchField.view { label = "Search blocks and exercises", value = model.search, onInput = SearchTyped } ]
        }
        [ today |> Optional.view (viewToday links)
        , viewChips model
        , Html.Lazy.lazy4 viewKinds links blocks preferences model
        ]


viewChips : Model -> Html Msg
viewChips model =
    let
        chip : String -> Shown -> Choice.Chip Msg
        chip label shown =
            { label = label, icon = Nothing, chosen = model.shown == shown, onPress = ShownChosen shown }
    in
    Choice.viewChips
        { label = "Show"
        , chips =
            chip "All" Everything
                :: PreferenceView.chips { chosen = chosenAmong model, onChoose = Chosen >> ShownChosen }
                ++ List.map (\kind -> chip (Block.kindName kind) (OfKind kind)) Block.allKinds
        }


chosenAmong : Model -> Maybe Preference
chosenAmong { shown } =
    case shown of
        Chosen preference ->
            Just preference

        Everything ->
            Nothing

        OfKind _ ->
            Nothing


found : Preferences -> List Block -> Model -> List Block
found preferences blocks { search, shown } =
    let
        wanted : String
        wanted =
            search |> String.trim |> String.toLower

        isFound : Block -> Bool
        isFound block =
            (block.name :: List.map .name (Prescription.exercises block.prescription))
                |> List.any (String.toLower >> String.contains wanted)

        isShown : Block -> Bool
        isShown block =
            case shown of
                Everything ->
                    True

                Chosen preference ->
                    preferenceFor preferences block == Just preference

                OfKind kind ->
                    block.kind == kind
    in
    List.filter (\block -> isShown block && isFound block) blocks


preferenceFor : Preferences -> Block -> Maybe Preference
preferenceFor preferences { id } =
    Preference.chosenFor (Preference.forBlock id) preferences


viewToday : Links Route -> Workout -> Html msg
viewToday links { name } =
    Html.p [ Attr.class "text-ink-soft" ]
        [ Html.span [] (LinkedText.view links "Open a block to add it to the workout of the day: ")
        , Html.a [ Attr.href (Route.toHref Route.Today), Attr.class "py-3.5 link-word" ] [ Html.text name ]
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewKinds : Links Route -> List Block -> Preferences -> Model -> Html Msg
viewKinds links blocks preferences model =
    let
        shown : List Block
        shown =
            found preferences blocks model

        ofKind : List Block -> Kind -> List Block
        ofKind among kind =
            List.filter (\block -> block.kind == kind) among
    in
    if List.isEmpty shown then
        Screen.message [ Html.text (explainNothingFound preferences blocks model) ]

    else
        let
            among : Maybe Preference
            among =
                chosenAmong model

            ordered : List Block
            ordered =
                List.concatMap (ofKind shown) Block.allKinds

            drawn : List Block
            drawn =
                List.take model.rowsDrawn ordered

            whenTakenBack : WhenTakenBack
            whenTakenBack =
                if among == Nothing then
                    Stays

                else
                    Leaves
        in
        Html.div [ Attr.class "flex flex-col gap-4" ]
            (List.map (\kind -> viewKind links whenTakenBack preferences kind (ofKind drawn kind)) Block.allKinds
                ++ [ if List.length shown > model.rowsDrawn then
                        RowList.nearEnd { drawn = model.rowsDrawn, onNear = EndNeared }

                     else
                        Html.text ""
                   ]
            )
            |> PreferenceView.viewBelowFavourites links
                { favourites = Preference.favouritesOnTop { search = model.search, among = among } (preferenceFor preferences) ordered
                , viewFavourites = viewRows Leaves preferences
                , title = Nothing
                }


explainNothingFound : Preferences -> List Block -> Model -> String
explainNothingFound preferences blocks { shown } =
    let
        nothingMatches : String
        nothingMatches =
            "No block matches your search."
    in
    case shown of
        Chosen preference ->
            if List.any (preferenceFor preferences >> (==) (Just preference)) blocks then
                nothingMatches

            else
                PreferenceView.explainNone { one = "block", article = "a", canAvoidHere = False } preference

        Everything ->
            nothingMatches

        OfKind _ ->
            nothingMatches


viewKind : Links Route -> WhenTakenBack -> Preferences -> Kind -> List Block -> Html Msg
viewKind links whenTakenBack preferences kind =
    Screen.sectionUnlessEmpty (LinkedText.viewTitle links (WordFor.kind kind) (Block.kindName kind))
        (viewRows whenTakenBack preferences)


viewRows : WhenTakenBack -> Preferences -> List Block -> Html Msg
viewRows whenTakenBack preferences =
    RowList.keyed { toKey = .id >> Id.toString, viewItem = \block -> Html.Lazy.lazy3 viewRow whenTakenBack (preferenceFor preferences block) block }


viewRow : WhenTakenBack -> Maybe Preference -> Block -> Html Msg
viewRow whenTakenBack chosen block =
    RowList.link { title = block.name, detail = Own.sayWhenOwn block (Block.describeWork block), href = Route.toHref (Route.Block block.id) }
        |> RowList.withAction (PreferenceView.viewInRow { name = block.name, chosen = chosen, onToggle = PreferencePressed whenTakenBack { subject = Preference.forBlock block.id, name = block.name } })
