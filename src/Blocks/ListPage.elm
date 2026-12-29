module Blocks.ListPage exposing (Model, Msg, init, showAll, showOnly, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Id
import Library.Own as Own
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
    { search : String, kind : Maybe Kind, rowsDrawn : Int }


type Msg
    = SearchTyped String
    | KindChosen (Maybe Kind)
    | EndNeared


init : Model
init =
    { search = "", kind = Nothing, rowsDrawn = RowList.rowsAtOnce }


showOnly : Kind -> Model
showOnly kind =
    { init | kind = Just kind }


showAll : Model -> Model
showAll =
    update (KindChosen Nothing)


update : Msg -> Model -> Model
update msg model =
    case msg of
        SearchTyped text ->
            { model | search = text, rowsDrawn = RowList.rowsAtOnce }

        KindChosen kind ->
            { model | kind = kind, rowsDrawn = RowList.rowsAtOnce }

        EndNeared ->
            { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }


view : Links Route -> Maybe Workout -> List Block -> Model -> Html Msg
view links today blocks model =
    Screen.viewWithSearch
        { title = LinkedText.viewTitle links (Word.definition Glossary.block) "Blocks"
        , search = [ SearchField.view { label = "Search blocks and exercises", value = model.search, onInput = SearchTyped } ]
        }
        [ today |> Optional.view (viewToday links)
        , viewChips model
        , Html.Lazy.lazy3 viewKinds links blocks model
        ]


viewChips : Model -> Html Msg
viewChips model =
    let
        chip : String -> Maybe Kind -> Choice.Chip Msg
        chip label kind =
            { label = label, icon = Nothing, chosen = model.kind == kind, onPress = KindChosen kind }
    in
    Choice.viewChips { label = "Show", chips = chip "All" Nothing :: List.map (\kind -> chip (Block.kindName kind) (Just kind)) Block.allKinds }


found : List Block -> Model -> List Block
found blocks { search, kind } =
    let
        wanted : String
        wanted =
            search |> String.trim |> String.toLower

        isFound : Block -> Bool
        isFound block =
            (block.name :: List.map .name (Prescription.exercises block.prescription))
                |> List.any (String.toLower >> String.contains wanted)
    in
    case kind of
        Just chosen ->
            List.filter (\block -> block.kind == chosen && isFound block) blocks

        Nothing ->
            List.filter isFound blocks


viewToday : Links Route -> Workout -> Html msg
viewToday links { name } =
    Html.p [ Attr.class "text-ink-soft" ]
        [ Html.span [] (LinkedText.view links "Open a block to add it to the workout of the day: ")
        , Html.a [ Attr.href (Route.toHref Route.Today), Attr.class "py-3.5 link-word" ] [ Html.text name ]
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewKinds : Links Route -> List Block -> Model -> Html Msg
viewKinds links blocks model =
    let
        shown : List Block
        shown =
            found blocks model

        ofKind : List Block -> Kind -> List Block
        ofKind among kind =
            List.filter (\block -> block.kind == kind) among
    in
    if List.isEmpty shown then
        Screen.message [ Html.text "No block matches your search." ]

    else
        let
            drawn : List Block
            drawn =
                List.concatMap (ofKind shown) Block.allKinds |> List.take model.rowsDrawn
        in
        Html.div [ Attr.class "flex flex-col gap-4" ]
            (List.map (\kind -> viewKind links kind (ofKind drawn kind)) Block.allKinds
                ++ [ if List.length shown > model.rowsDrawn then
                        RowList.nearEnd { drawn = model.rowsDrawn, onNear = EndNeared }

                     else
                        Html.text ""
                   ]
            )


viewKind : Links Route -> Kind -> List Block -> Html Msg
viewKind links kind =
    Screen.sectionUnlessEmpty (LinkedText.viewTitle links (WordFor.kind kind) (Block.kindName kind))
        (RowList.keyed { toKey = .id >> Id.toString, viewItem = viewRow })


viewRow : Block -> Html msg
viewRow block =
    RowList.link { title = block.name, detail = Own.sayWhenOwn block (Block.describeWork block), href = Route.toHref (Route.Block block.id) }
