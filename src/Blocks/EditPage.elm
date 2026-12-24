module Blocks.EditPage exposing (Effect(..), Model, Msg(..), blank, init, update, view)

import Blocks.PrescriptionField as PrescriptionField
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Route exposing (Route)
import Timer.Format exposing (Format(..))
import UI.Choice as Choice
import UI.DeleteButton as DeleteButton
import UI.Picker as Picker
import UI.SaveButton as SaveButton
import UI.Screen as Screen
import UI.TextField as TextField
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Set as Set


type alias Model =
    { block : Block
    , isAskingToDelete : Bool
    }


type Msg
    = Changed Block
    | SavePressed
    | DeletePressed
    | DeleteCancelled
    | DeleteConfirmed


type Effect
    = NoEffect
    | Save Block
    | Delete Block


init : Block -> Model
init block =
    { block = block, isAskingToDelete = False }


{-| Like a copy from the library, it gets an id of its own when it is saved.
-}
blank : Exercise -> Block
blank exercise =
    { id = "new"
    , name = ""
    , kind = Main Metcon
    , company = Solo
    , prescription = { format = Amrap { seconds = 10 * 60 }, rounds = ( ( Set.reps 10 exercise, [] ), [] ) }
    , pairings = []
    }


update : Msg -> Model -> ( Model, Effect )
update msg ({ block } as model) =
    case msg of
        Changed changed ->
            ( { model | block = changed }, NoEffect )

        SavePressed ->
            ( model, Save { block | name = String.trim block.name } )

        DeletePressed ->
            ( { model | isAskingToDelete = True }, NoEffect )

        DeleteCancelled ->
            ( { model | isAskingToDelete = False }, NoEffect )

        DeleteConfirmed ->
            ( model, Delete block )


view : Links Route -> { title : String, canDelete : Bool, usedBy : List String, breaks : Block -> List String } -> { exercises : List Exercise, blocks : List Block } -> Model -> Html Msg
view links { title, canDelete, usedBy, breaks } { exercises, blocks } { block, isAskingToDelete } =
    Screen.viewWithActions
        (SaveButton.view
            (if String.length (String.trim block.name) < 2 then
                Err [ Html.text "Give it a name to save it." ]

             else
                case breaks block of
                    [] ->
                        Ok SavePressed

                    broken ->
                        Err (LinkedText.view links ("As a " ++ Block.kindName block.kind ++ " block it no longer fits where it is in " ++ String.join ", " broken ++ "."))
            )
        )
        (Html.text title)
        [ TextField.view { label = "Name", value = block.name, onInput = \name -> Changed { block | name = name } }
        , Choice.view
            { title = LinkedText.viewWord links (Word.definition Glossary.kind) "Kind"
            , options =
                [ WarmUp, SkillBlock, Main Strength, Main Metcon ]
                    |> List.map (\kind -> { label = Block.kindName kind, chosen = block.kind == kind, onPress = Changed { block | kind = kind } })
            }
        , Choice.view
            { title = LinkedText.viewWord links (Word.definition Glossary.company) "Who it is for"
            , options =
                [ ( "One person", Solo ), ( "Partners", WithPartner ) ]
                    |> List.map (\( label, company ) -> { label = label, chosen = block.company == company, onPress = Changed { block | company = company } })
            }
        , PrescriptionField.view links exercises (\prescription -> Changed { block | prescription = prescription }) block.prescription
        , Picker.view
            { title = LinkedText.viewWord links (Word.definition Glossary.pairing) "Goes well with"
            , label = "Add a pairing"
            , onChange = \pairings -> Changed { block | pairings = pairings }
            }
            { chosen = block.pairings
            , options =
                blocks
                    |> List.filter (\{ id } -> id /= block.id)
                    |> List.sortBy .name
                    |> List.map (\{ id, name, kind } -> { id = id, name = name ++ " (" ++ Block.kindName kind ++ ")" })
            }
        , case ( canDelete, usedBy ) of
            ( False, _ ) ->
                Html.text ""

            ( True, [] ) ->
                DeleteButton.view
                    { name = block.name
                    , isAsking = isAskingToDelete
                    , onPress = DeletePressed
                    , onConfirm = DeleteConfirmed
                    , onCancel = DeleteCancelled
                    }

            ( True, users ) ->
                Screen.message [ Html.text ("You cannot delete it while it is used by " ++ String.join ", " users ++ ".") ]
        ]
