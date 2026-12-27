module Blocks.ListPage exposing (Effect(..), Model, Msg, init, update, view)

import Blocks.AddToToday as AddToToday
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
import Workouts.Workout exposing (Workout)


type alias Model =
    { rowsDrawn : Int }


type Msg
    = EndNeared
    | AddToTodayMsg AddToToday.Msg


type Effect
    = NoEffect
    | ChangeToday AddToToday.Effect


init : Model
init =
    { rowsDrawn = RowList.rowsAtOnce }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        EndNeared ->
            ( { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }, NoEffect )

        AddToTodayMsg addMsg ->
            ( model, ChangeToday (AddToToday.update addMsg) )


view : Links Route -> Maybe Workout -> List Block -> Model -> Html Msg
view links today blocks { rowsDrawn } =
    Screen.view (LinkedText.viewTitle links (Word.definition Glossary.block) "Blocks")
        [ today |> Maybe.map viewToday |> Maybe.withDefault (Html.text "")
        , Html.Lazy.lazy4 viewKinds links today blocks rowsDrawn
        ]


viewToday : Workout -> Html msg
viewToday { name } =
    Html.p [ Attr.class "text-ink-soft" ]
        [ Html.text "Add a block to today's workout: "
        , Html.a [ Attr.href (Route.toHref Route.Today), Attr.class "py-3.5 link-word" ] [ Html.text name ]
        ]


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewKinds : Links Route -> Maybe Workout -> List Block -> Int -> Html Msg
viewKinds links today blocks rowsDrawn =
    let
        ofKind : List Block -> Kind -> List Block
        ofKind among kind =
            List.filter (\block -> block.kind == kind) among

        drawn : List Block
        drawn =
            List.concatMap (ofKind blocks) Block.kinds |> List.take rowsDrawn
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        (List.map (\kind -> viewKind links today kind (ofKind drawn kind)) Block.kinds
            ++ [ if List.length blocks > rowsDrawn then
                    RowList.nearEnd { drawn = rowsDrawn, onNear = EndNeared }

                 else
                    Html.text ""
               ]
        )


viewKind : Links Route -> Maybe Workout -> Kind -> List Block -> Html Msg
viewKind links today kind =
    Screen.sectionUnlessEmpty (LinkedText.viewTitle links (WordFor.kind kind) (Block.kindName kind))
        (RowList.keyed { toKey = .id, viewItem = viewRow today })


viewRow : Maybe Workout -> Block -> Html Msg
viewRow today block =
    RowList.link { title = block.name, detail = Own.sayWhenOwn block (Block.describeWork block), href = Route.toHref (Route.Block block.id) }
        |> (case today of
                Just workout ->
                    RowList.withAction (AddToToday.viewIcon workout block |> Html.map AddToTodayMsg)

                Nothing ->
                    identity
           )
