module Blocks.ListPage exposing (Model, Msg, init, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Library.Own as Own
import Route exposing (Route)
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block, Kind)


type alias Model =
    { rowsDrawn : Int }


type Msg
    = EndNeared


init : Model
init =
    { rowsDrawn = RowList.rowsAtOnce }


update : Msg -> Model -> Model
update msg model =
    case msg of
        EndNeared ->
            { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }


view : Links Route -> List Block -> Model -> Html Msg
view links blocks { rowsDrawn } =
    Screen.view (LinkedText.viewTitle links (Word.definition Glossary.block) "Blocks")
        [ Html.Lazy.lazy3 viewKinds links blocks rowsDrawn ]


{-| Lazy, as it goes through all the blocks, and Main draws the screen again when you have scrolled.
-}
viewKinds : Links Route -> List Block -> Int -> Html Msg
viewKinds links blocks rowsDrawn =
    let
        ofKind : List Block -> Kind -> List Block
        ofKind among kind =
            List.filter (\block -> block.kind == kind) among

        drawn : List Block
        drawn =
            List.concatMap (ofKind blocks) Block.kinds |> List.take rowsDrawn
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        (List.map (\kind -> viewKind links kind (ofKind drawn kind)) Block.kinds
            ++ [ if List.length blocks > rowsDrawn then
                    RowList.nearEnd { drawn = rowsDrawn, onNear = EndNeared }

                 else
                    Html.text ""
               ]
        )


viewKind : Links Route -> Kind -> List Block -> Html Msg
viewKind links kind =
    Screen.sectionUnlessEmpty (LinkedText.viewTitle links (WordFor.kind kind) (Block.kindName kind))
        (RowList.keyed { toKey = .id, viewItem = viewRow })


viewRow : Block -> Html msg
viewRow block =
    RowList.link { title = block.name, detail = Own.sayWhenOwn block (Block.describeWork block), href = Route.toHref (Route.Block block.id) }
