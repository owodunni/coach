module Exercises.EditPage exposing (Effect(..), Model, Msg(..), blank, init, update, view)

import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise as Exercise exposing (Exercise, Skill(..), Substitute(..))
import Html exposing (Html)
import Route exposing (Route)
import UI.DeleteQuestion as DeleteQuestion
import UI.Picker as Picker
import UI.SaveButton as SaveButton
import UI.Screen as Screen
import UI.Stepper as Stepper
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
    | StepsTyped String
    | ScalingsTyped String
    | SavePressed
    | DeletePressed
    | DeleteCancelled
    | DeleteConfirmed


type Effect
    = NoEffect
    | Save Exercise
    | Delete String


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
    { id = "new", name = "", equipment = [], summary = "", steps = [], skills = [], scalings = [], substitutes = [], video = Nothing, sources = [] }


update : Msg -> Model -> ( Model, Effect )
update msg ({ exercise } as model) =
    case msg of
        Changed changed ->
            ( { model | exercise = changed }, NoEffect )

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
            ( model, Delete exercise.id )


lines : String -> List String
lines =
    String.lines >> List.map String.trim >> List.filter ((/=) "")


view : Links Route -> { title : String, usedBy : List String } -> { equipment : List Equipment, offered : List Exercise, known : List Exercise } -> Model -> Html Msg
view links { title, usedBy } { equipment, offered, known } { exercise, steps, scalings, isAskingToDelete } =
    let
        others : List Exercise
        others =
            offered |> List.filter (\{ id } -> id /= exercise.id) |> List.sortBy .name

        substitutes : List Exercise
        substitutes =
            Exercise.substitutes known exercise |> List.map Tuple.second

        equipmentToChooseFrom : List Equipment
        equipmentToChooseFrom =
            including exercise.equipment equipment

        toOption : { a | id : String, name : String } -> { id : String, name : String }
        toOption { id, name } =
            { id = id, name = name }

        withIds : List String -> List Exercise
        withIds ids =
            List.filter (\{ id } -> List.member id ids) known
    in
    Screen.viewWithActions
        (if isAskingToDelete then
            DeleteQuestion.view { name = exercise.name, usedBy = usedBy, onConfirm = DeleteConfirmed, onCancel = DeleteCancelled }

         else
            SaveButton.view
                (if String.length (String.trim exercise.name) < 2 then
                    Err [ Html.text "Give it a name to save it." ]

                 else
                    Ok SavePressed
                )
        )
        (Html.text title)
        [ TextField.view { label = "Name", value = exercise.name, onInput = \name -> Changed { exercise | name = name } }
        , TextField.view { label = "What it is, in short", value = exercise.summary, onInput = \summary -> Changed { exercise | summary = summary } }
        , Picker.view
            { title = LinkedText.viewTitle links (Word.definition Glossary.equipment) "Equipment"
            , label = "Add equipment"
            , onChange = \chosen -> Changed { exercise | equipment = List.filter (\{ id } -> List.member id chosen) equipmentToChooseFrom }
            }
            { chosen = List.map .id exercise.equipment, options = List.map toOption equipmentToChooseFrom }
        , TextField.viewLines { label = "Steps", value = steps, onInput = StepsTyped }
        , TextField.viewLines { label = "Scalings", value = scalings, onInput = ScalingsTyped }
        , Picker.view
            { title = LinkedText.viewTitle links (Word.definition Glossary.skill) "Skills to practise first"
            , label = "Add a skill"
            , onChange = \chosen -> Changed { exercise | skills = withIds chosen |> List.map Skill }
            }
            { chosen = List.map .id (Exercise.skills exercise), options = List.map toOption (including (Exercise.skills exercise) (List.filter (Exercise.needs exercise.id >> not) others)) }
        , Picker.viewWith (viewTimesAsMuch exercise)
            { title = LinkedText.viewTitle links (Word.definition Glossary.substitute) "Do this instead"
            , label = "Add a substitute"
            , onChange = \chosen -> Changed { exercise | substitutes = List.map (substituteIn exercise) chosen }
            }
            { chosen = List.map .id substitutes, options = List.map toOption (including substitutes others) }
        ]


substituteIn : Exercise -> String -> Substitute
substituteIn { substitutes } chosen =
    substitutes
        |> List.filter (\(Substitute _ id) -> id == chosen)
        |> List.head
        |> Maybe.withDefault (Substitute 1 chosen)


viewTimesAsMuch : Exercise -> { id : String, name : String } -> Html Msg
viewTimesAsMuch exercise { id, name } =
    let
        (Substitute times _) =
            substituteIn exercise id

        change : Float -> Maybe Msg
        change by =
            let
                changed : Float
                changed =
                    toFloat (round ((times + by) * 100)) / 100
            in
            if changed >= 0.1 && changed <= 10 then
                Just
                    (Changed
                        { exercise
                            | substitutes =
                                exercise.substitutes
                                    |> List.map
                                        (\((Substitute _ other) as substitute) ->
                                            if other == id then
                                                Substitute changed id

                                            else
                                                substitute
                                        )
                        }
                    )

            else
                Nothing
    in
    Stepper.view
        { label = "Times as much " ++ name
        , shownLabel = Html.text "Times as much"
        , value = String.fromFloat times ++ "×"
        , less = change -1
        , more = change 1
        }


including : List { a | id : String } -> List { a | id : String } -> List { a | id : String }
including chosen offered =
    List.filter (\{ id } -> not (List.any (.id >> (==) id) offered)) chosen ++ offered
