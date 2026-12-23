module Workouts.Page exposing (Effect(..), Model, Msg, Place, init, update, viewBriefing, viewList)

import Dict exposing (Dict)
import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format
import UI.Button as Button
import UI.Choice as Choice
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Attempt as Attempt exposing (Attempt, Change, Rating(..))
import Workouts.Block as Block exposing (Block)
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription, Row)
import Workouts.Workout as Workout exposing (Company(..), Workout)


type alias Model =
    Dict Place Change


type alias Place =
    ( String, Int, String )


type Msg
    = ChangeChosen Place (Maybe Change)
    | StartPressed Workout


type Effect
    = NoEffect
    | StartClock (NonEmpty Attempt)


init : Model
init =
    Dict.empty


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        ChangeChosen place change ->
            ( Dict.update place (\_ -> change) model, NoEffect )

        StartPressed workout ->
            ( model, StartClock (numberedBlocks workout |> NonEmpty.map (\( number, block ) -> startAttempt workout number block model)) )


numberedBlocks : Workout -> NonEmpty ( Int, Block )
numberedBlocks workout =
    let
        ( first, others ) =
            Workout.blocks workout
    in
    ( ( 0, first ), List.indexedMap (\index block -> ( index + 1, block )) others )


startAttempt : Workout -> Int -> Block -> Model -> Attempt
startAttempt workout number block model =
    Attempt.start (\exercise -> Dict.get (placeOf workout number exercise) model) block


placeOf : Workout -> Int -> Exercise -> Place
placeOf workout blockNumber exercise =
    ( workout.id, blockNumber, exercise.id )


viewList : Links Route -> List Workout -> Html msg
viewList links workouts =
    Screen.view (LinkedText.viewWord links (Word.definition Glossary.workout) "Workouts")
        [ Button.link { label = "Import a workout", href = Route.toHref Route.Import }
        , workouts
            |> List.map (\workout -> { title = workout.name, detail = String.join " · " (Workout.describe workout :: needs workout), href = Route.toHref (Route.Workout workout.id) })
            |> RowList.links
        ]


needs : Workout -> List String
needs workout =
    List.map Equipment.name (Workout.equipment workout)
        ++ (case workout.company of
                Solo ->
                    []

                WithPartner ->
                    [ "With a partner" ]
           )


viewBriefing : Links Route -> Workout -> Model -> Html Msg
viewBriefing links workout model =
    Screen.view (Html.text workout.name)
        [ Html.p [ Attr.class "font-semibold" ] (Html.text (Workout.describe workout) :: viewNeeds links workout)
        , Html.div [ Attr.class "flex flex-col gap-8" ]
            (numberedBlocks workout
                |> NonEmpty.toList
                |> List.map (\( number, block ) -> viewBlock links (placeOf workout number) (startAttempt workout number block model) model)
            )
        , Button.primary { label = "Start the clock", onPress = StartPressed workout }
        ]


viewNeeds : Links Route -> Workout -> List (Html msg)
viewNeeds links workout =
    let
        equipment : List (Html msg)
        equipment =
            case Workout.equipment workout of
                [] ->
                    []

                needed ->
                    [ needed |> List.map Equipment.name |> String.join ", " |> LinkedText.viewWord links (Word.definition Glossary.equipment) ]

        company : List (Html msg)
        company =
            case workout.company of
                Solo ->
                    []

                WithPartner ->
                    [ LinkedText.viewWord links (Word.definition Glossary.company) "With a partner" ]
    in
    List.concatMap (\need -> [ Html.text " · ", need ]) (equipment ++ company)


viewBlock : Links Route -> (Exercise -> Place) -> Attempt -> Model -> Html Msg
viewBlock links toPlace attempt model =
    let
        { block } =
            attempt

        { format } =
            block.prescription
    in
    Html.section [ Attr.class "flex flex-col gap-3" ]
        [ Html.div [ Attr.class "flex flex-col gap-1" ]
            [ Html.h2 [ Attr.class "text-xl font-bold" ] [ LinkedText.viewWord links (WordFor.kind block.kind) (Block.kindName block.kind) ]
            , Html.p [ Attr.class "font-medium" ] [ LinkedText.viewWord links (WordFor.format format) (Format.describe format) ]
            , Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links (Format.explain format))
            ]
        , viewRounds (Attempt.prescriptionWithChanges attempt)
        , case Attempt.changeableExercises block of
            [] ->
                Html.text ""

            changeable ->
                Html.details [ Attr.class "rounded-lg border border-line bg-card px-4" ]
                    [ Html.summary [ Attr.class "min-h-11 cursor-pointer py-3" ]
                        [ Html.span [ Attr.class "font-semibold" ] [ Html.text (Attempt.ratingName (Attempt.rating attempt)) ]
                        , Html.span [ Attr.class "text-ink-soft" ] [ Html.text " · Change an exercise" ]
                        ]
                    , Html.div [ Attr.class "flex flex-col gap-5 pt-2 pb-4" ]
                        (viewRating links (Attempt.rating attempt)
                            :: List.map (\( exercise, changes ) -> viewChanges (toPlace exercise) exercise changes model) changeable
                        )
                    ]
        ]


viewRating : Links Route -> Rating -> Html msg
viewRating links rating =
    let
        { title, summary } =
            case rating of
                Rx ->
                    Word.definition Glossary.rx

                Scaled ->
                    Word.definition Glossary.scaled
    in
    Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links (title ++ ". " ++ summary))


viewChanges : Place -> Exercise -> List Change -> Model -> Html Msg
viewChanges place exercise changes model =
    let
        chosen : Maybe Change
        chosen =
            Dict.get place model
    in
    Choice.view
        { title = Html.text exercise.name
        , options =
            (( "As prescribed", Nothing ) :: List.map (\change -> ( Attempt.changeName change, Just change )) changes)
                |> List.map (\( label, change ) -> { label = label, chosen = chosen == change, onPress = ChangeChosen place change })
        }


viewRounds : Prescription -> Html msg
viewRounds prescription =
    Html.div [ Attr.class "flex flex-col gap-3" ]
        [ case Prescription.overview prescription of
            EveryRound rows ->
                viewRows rows

            RoundByRound rounds ->
                Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList rounds |> List.indexedMap viewNumberedRound)
        , if Prescription.startsOver prescription then
            Html.p [ Attr.class "text-ink-soft" ] [ Html.text "Then start over." ]

          else
            Html.text ""
        ]


viewNumberedRound : Int -> List Row -> Html msg
viewNumberedRound index rows =
    Html.div [ Attr.class "flex flex-col gap-2" ]
        [ Html.h3 [ Attr.class "font-medium" ] [ Html.text ("Round " ++ String.fromInt (index + 1)) ]
        , viewRows rows
        ]


viewRows : List Row -> Html msg
viewRows =
    List.map
        (\{ amount, name, exercise } ->
            { title = amount ++ " " ++ name
            , detail = exercise.summary
            , href = Route.toHref (Route.Exercise exercise.id)
            }
        )
        >> RowList.links
