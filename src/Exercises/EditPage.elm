module Exercises.EditPage exposing (Effect(..), Model, Msg(..), blank, init, update, view)

import Exercises.Equipment as Equipment exposing (Equipment)
import Exercises.Exercise as Exercise exposing (Exercise, Skill(..), Substitute(..))
import Html exposing (Html)
import Route exposing (Route)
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


{-| The steps and scalings are as they were typed, or an empty line would vanish under the cursor.
-}
type alias Model =
    { exercise : Exercise
    , steps : String
    , scalings : String
    , isAskingToDelete : Bool
    }


type Msg
    = Changed Exercise
    | EquipmentToggled Equipment
    | StepsTyped String
    | ScalingsTyped String
    | SavePressed
    | DeletePressed
    | DeleteCancelled
    | DeleteConfirmed


type Effect
    = NoEffect
    | Save Exercise
    | Delete Exercise


init : Exercise -> Model
init exercise =
    { exercise = exercise
    , steps = String.join "\n" exercise.steps
    , scalings = String.join "\n" exercise.scalings
    , isAskingToDelete = False
    }


{-| Like a copy from the library, it gets an id of its own when it is saved.
-}
blank : Exercise
blank =
    { id = "new", name = "", equipment = [], summary = "", steps = [], skills = [], scalings = [], substitutes = [] }


update : Msg -> Model -> ( Model, Effect )
update msg ({ exercise } as model) =
    case msg of
        Changed changed ->
            ( { model | exercise = changed }, NoEffect )

        EquipmentToggled item ->
            ( { model
                | exercise =
                    { exercise
                        | equipment =
                            if List.member item exercise.equipment then
                                List.filter ((/=) item) exercise.equipment

                            else
                                exercise.equipment ++ [ item ]
                    }
              }
            , NoEffect
            )

        StepsTyped steps ->
            ( { model | steps = steps }, NoEffect )

        ScalingsTyped scalings ->
            ( { model | scalings = scalings }, NoEffect )

        SavePressed ->
            ( model
            , Save
                { exercise
                    | name = String.trim exercise.name
                    , summary = String.trim exercise.summary
                    , steps = lines model.steps
                    , scalings = lines model.scalings
                }
            )

        DeletePressed ->
            ( { model | isAskingToDelete = True }, NoEffect )

        DeleteCancelled ->
            ( { model | isAskingToDelete = False }, NoEffect )

        DeleteConfirmed ->
            ( model, Delete exercise )


lines : String -> List String
lines =
    String.lines >> List.map String.trim >> List.filter ((/=) "")


view : Links Route -> { title : String, canDelete : Bool, usedBy : List String } -> { offered : List Exercise, known : List Exercise } -> Model -> Html Msg
view links { title, canDelete, usedBy } { offered, known } { exercise, steps, scalings, isAskingToDelete } =
    let
        toChooseFrom : List Exercise
        toChooseFrom =
            offered |> List.filter (Exercise.needs exercise.id >> not) |> List.sortBy .name

        withChosen : List Exercise -> List Exercise
        withChosen chosen =
            List.filter (\{ id } -> not (List.any (.id >> (==) id) toChooseFrom)) chosen ++ toChooseFrom

        toOption : Exercise -> { id : String, name : String }
        toOption { id, name } =
            { id = id, name = name }

        withIds : List String -> List Exercise
        withIds ids =
            List.filter (\{ id } -> List.member id ids) known
    in
    Screen.viewWithActions
        (SaveButton.view
            (if String.length (String.trim exercise.name) < 2 then
                Err [ Html.text "Give it a name to save it." ]

             else
                Ok SavePressed
            )
        )
        (Html.text title)
        [ TextField.view { label = "Name", value = exercise.name, onInput = \name -> Changed { exercise | name = name } }
        , TextField.view { label = "What it is, in short", value = exercise.summary, onInput = \summary -> Changed { exercise | summary = summary } }
        , Choice.view
            { title = LinkedText.viewWord links (Word.definition Glossary.equipment) "Equipment"
            , options =
                Equipment.all
                    |> List.map (\item -> { label = Equipment.name item, chosen = List.member item exercise.equipment, onPress = EquipmentToggled item })
            }
        , TextField.viewLines { label = "Steps", value = steps, onInput = StepsTyped }
        , TextField.viewLines { label = "Scalings", value = scalings, onInput = ScalingsTyped }
        , Picker.view
            { title = LinkedText.viewWord links (Word.definition Glossary.skill) "Skills to practise first"
            , label = "Add a skill"
            , onChange = \chosen -> Changed { exercise | skills = withIds chosen |> List.map Skill }
            }
            { chosen = List.map .id (Exercise.skills exercise), options = List.map toOption (withChosen (Exercise.skills exercise)) }
        , Picker.view
            { title = LinkedText.viewWord links (Word.definition Glossary.substitute) "Without the equipment"
            , label = "Add a substitute"
            , onChange = \chosen -> Changed { exercise | substitutes = withIds chosen |> List.map Substitute }
            }
            { chosen = List.map .id (Exercise.substitutes exercise), options = List.map toOption (withChosen (Exercise.substitutes exercise)) }
        , case ( canDelete, usedBy ) of
            ( False, _ ) ->
                Html.text ""

            ( True, [] ) ->
                DeleteButton.view
                    { name = exercise.name
                    , isAsking = isAskingToDelete
                    , onPress = DeletePressed
                    , onConfirm = DeleteConfirmed
                    , onCancel = DeleteCancelled
                    }

            ( True, users ) ->
                Screen.message [ Html.text ("You cannot delete it while it is used by " ++ String.join ", " users ++ ".") ]
        ]
