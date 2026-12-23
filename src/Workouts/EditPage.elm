module Workouts.EditPage exposing (Effect(..), Model, Msg(..), blank, init, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import UI.Button as Button
import UI.DeleteButton as DeleteButton
import UI.Icon as Icon
import UI.RowList as RowList
import UI.SaveButton as SaveButton
import UI.Screen as Screen
import UI.Select as Select
import UI.TextField as TextField
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Workout as Workout exposing (Workout)


{-| Until it is saved, the blocks can be in an order that is not a workout.
-}
type alias Model =
    { id : String
    , name : String
    , blocks : List Block
    , isAskingToDelete : Bool
    }


type Msg
    = NameTyped String
    | BlocksChanged (List Block)
    | Saved Workout
    | DeletePressed
    | DeleteCancelled
    | DeleteConfirmed


type Effect
    = NoEffect
    | Save Workout
    | Delete { id : String }


init : Workout -> Model
init { id, name, blocks } =
    { id = id, name = name, blocks = NonEmpty.toList blocks, isAskingToDelete = False }


{-| Like a copy from the library, it gets an id of its own when it is saved.
-}
blank : Model
blank =
    { id = "new", name = "", blocks = [], isAskingToDelete = False }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        NameTyped name ->
            ( { model | name = name }, NoEffect )

        BlocksChanged blocks ->
            ( { model | blocks = blocks }, NoEffect )

        Saved workout ->
            ( model, Save workout )

        DeletePressed ->
            ( { model | isAskingToDelete = True }, NoEffect )

        DeleteCancelled ->
            ( { model | isAskingToDelete = False }, NoEffect )

        DeleteConfirmed ->
            ( model, Delete { id = model.id } )


finished : Model -> Result String Workout
finished { id, name, blocks } =
    Workout.arrange blocks
        |> Result.andThen
            (\arranged ->
                if String.length (String.trim name) < 2 then
                    Err "Give it a name to save it."

                else
                    Ok { id = id, name = String.trim name, blocks = arranged }
            )


view : Links Route -> { title : String, canDelete : Bool } -> List Block -> Model -> Html Msg
view links { title, canDelete } allBlocks model =
    let
        others : List Block
        others =
            List.filter (\block -> not (List.any (hasSameId block) model.blocks)) allBlocks
    in
    Screen.viewWithActions (SaveButton.view (finished model |> Result.map Saved |> Result.mapError (LinkedText.view links)))
        (Html.text title)
        [ TextField.view { label = "Name", value = model.name, onInput = NameTyped }
        , model.blocks
            |> Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.block) "Blocks")
                (List.indexedMap (viewBlock model.blocks) >> RowList.view)
        , others
            |> List.filter (\other -> List.any (Block.arePaired other) model.blocks)
            |> Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.pairing) "Goes well with these")
                (List.map (viewPairing model.blocks) >> RowList.view)
        , Screen.section (Html.text "Add a block")
            (Html.div [ Attr.class "flex flex-col gap-4" ]
                (List.map (viewKind model.blocks others) [ WarmUp, SkillBlock, Main Strength, Main Metcon ]
                    ++ [ Button.secondaryLink { label = "Make a new block", href = Route.toHref Route.NewBlock } ]
                )
            )
        , if canDelete then
            DeleteButton.view
                { name = model.name
                , isAsking = model.isAskingToDelete
                , onPress = DeletePressed
                , onConfirm = DeleteConfirmed
                , onCancel = DeleteCancelled
                }

          else
            Html.text ""
        ]


hasSameId : Block -> Block -> Bool
hasSameId one other =
    one.id == other.id


viewBlock : List Block -> Int -> Block -> Html Msg
viewBlock blocks index block =
    let
        withoutIt : List Block
        withoutIt =
            List.take index blocks ++ List.drop (index + 1) blocks
    in
    viewRow block
        [ if index == 0 then
            Html.text ""

          else
            Button.icon
                { label = "Move " ++ block.name ++ " up"
                , icon = Icon.up
                , onPress = BlocksChanged (List.take (index - 1) withoutIt ++ block :: List.drop (index - 1) withoutIt)
                }
        , Button.close { label = "Remove " ++ block.name, onPress = BlocksChanged withoutIt }
        ]


viewPairing : List Block -> Block -> Html Msg
viewPairing blocks block =
    viewRow block
        [ Button.icon { label = "Add " ++ block.name, icon = Icon.plus, onPress = BlocksChanged (Workout.insert block blocks) } ]


viewRow : Block -> List (Html msg) -> Html msg
viewRow block buttons =
    Html.div [ Attr.class "flex min-h-14 items-center py-1 pr-1 pl-4" ]
        (Html.div [ Attr.class "flex min-w-0 flex-1 flex-col" ]
            [ Html.span [ Attr.class "font-strong" ] [ Html.text block.name ]
            , Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text (Block.describe block) ]
            ]
            :: buttons
        )


viewKind : List Block -> List Block -> Kind -> Html Msg
viewKind blocks others kind =
    Select.view
        { label = Block.kindName kind
        , options =
            { label = "Choose one", chosen = True, onPress = BlocksChanged blocks }
                :: (others
                        |> List.filter (\other -> other.kind == kind)
                        |> List.sortBy .name
                        |> List.map (\block -> { label = block.name, chosen = False, onPress = BlocksChanged (Workout.insert block blocks) })
                   )
        }
