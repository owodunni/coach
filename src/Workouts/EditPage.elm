module Workouts.EditPage exposing (Effect(..), Model, Msg(..), blank, init, update, view)

import Exercises.Source exposing (Source)
import Exercises.Video exposing (Video)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import UI.Button as Button
import UI.DeleteQuestion as DeleteQuestion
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
import Workouts.Block as Block exposing (Block, Kind)
import Workouts.Composer as Composer
import Workouts.Remix as Remix
import Workouts.Workout as Workout exposing (Workout)


{-| Until it is saved, the blocks can be in an order that is not a workout.
-}
type alias Model =
    { id : String
    , name : String
    , blocks : List Block
    , video : Maybe Video
    , sources : List Source
    , before : Maybe Workout
    , composed : Maybe Workout
    , isAskingToDelete : Bool
    }


type Msg
    = NameTyped String
    | BlocksChanged (List Block)
    | Composed Workout
    | Saved Workout
    | DeletePressed
    | DeleteCancelled
    | DeleteConfirmed


type Effect
    = NoEffect
    | Save Workout
    | Delete String


init : Workout -> Model
init ({ id, name, blocks, video, sources } as workout) =
    { id = id, name = name, blocks = NonEmpty.toList blocks, video = video, sources = sources, before = Just workout, composed = Nothing, isAskingToDelete = False }


{-| Like a copy from the library, it gets an id of its own when it is saved.
-}
blank : Model
blank =
    { id = "new", name = "", blocks = [], video = Nothing, sources = [], before = Nothing, composed = Nothing, isAskingToDelete = False }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        NameTyped name ->
            ( { model | name = name }, NoEffect )

        BlocksChanged blocks ->
            ( { model | blocks = blocks }, NoEffect )

        Composed workout ->
            ( { model
                | name =
                    if String.trim model.name == "" || Just model.name == Maybe.map .name model.composed then
                        workout.name

                    else
                        model.name
                , blocks = NonEmpty.toList workout.blocks
                , composed = Just workout
              }
            , NoEffect
            )

        Saved workout ->
            ( model, Save workout )

        DeletePressed ->
            ( { model | isAskingToDelete = True }, NoEffect )

        DeleteCancelled ->
            ( { model | isAskingToDelete = False }, NoEffect )

        DeleteConfirmed ->
            ( model, Delete model.id )


finished : Model -> Result String Workout
finished { id, name, blocks, video, sources, before } =
    Workout.arrange blocks
        |> Result.andThen
            (\arranged ->
                if String.length (String.trim name) < 2 then
                    Err "Give it a name to save it."

                else
                    Ok { id = id, name = String.trim name, blocks = arranged, video = video, sources = sources, remix = before |> Maybe.andThen (Remix.editedTo blocks) }
            )


{-| What the app composes, it only offers in place of nothing or of another that it composed, so that no work
of yours is lost.
-}
nextComposed : List Workout -> Model -> Maybe Workout
nextComposed offered { blocks, composed } =
    case ( blocks, composed ) of
        ( [], _ ) ->
            List.head offered

        ( _, Just workout ) ->
            if List.map .id (NonEmpty.toList workout.blocks) == List.map .id blocks then
                Composer.after workout.id offered

            else
                Nothing

        ( _, Nothing ) ->
            Nothing


view : Links Route -> { title : String, composed : List Workout } -> List Block -> Model -> Html Msg
view links { title, composed } allBlocks model =
    let
        others : List Block
        others =
            List.filter (\block -> not (List.any (hasSameId block) model.blocks)) allBlocks
    in
    Screen.viewWithActions
        (if model.isAskingToDelete then
            DeleteQuestion.view { name = model.name, usedBy = [], onConfirm = DeleteConfirmed, onCancel = DeleteCancelled }

         else
            SaveButton.view (finished model |> Result.map Saved |> Result.mapError (LinkedText.view links))
        )
        (Html.text title)
        [ TextField.view { label = "Name", value = model.name, onInput = NameTyped }
        , viewBlocks links model (nextComposed composed model)
        , others
            |> List.filter (\other -> List.any (Block.arePaired other) model.blocks)
            |> Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.pairing) "Goes well with these")
                (List.map (viewPairing model.blocks) >> RowList.view)
        , Screen.sectionWithAction (Html.text "Add a block")
            (Button.quietLink { label = "New block", href = Route.toHref Route.NewBlock })
            (Html.div [ Attr.class "flex flex-col gap-4" ]
                (List.map (viewKind model.blocks others) Block.kinds)
            )
        ]


viewBlocks : Links Route -> Model -> Maybe Workout -> Html Msg
viewBlocks links { blocks } next =
    let
        ( compose, content ) =
            if List.isEmpty blocks then
                ( "Compose for me"
                , Screen.message
                    (LinkedText.view links
                        (if next == Nothing then
                            "Add them below."

                         else
                            "Add them below, or let the app compose a workout that fits your filter."
                        )
                    )
                )

            else
                ( "Compose another", List.indexedMap (viewBlock blocks) blocks |> RowList.view )
    in
    Screen.sectionWithAction (LinkedText.viewTitle links (Word.definition Glossary.block) "Blocks")
        (next |> Maybe.map (\workout -> Button.quiet { label = compose, onPress = Composed workout }) |> Maybe.withDefault (Html.text ""))
        content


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
