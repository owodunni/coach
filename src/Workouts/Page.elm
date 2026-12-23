module Workouts.Page exposing (Effect(..), Model, Msg, Place, init, update, viewBriefing, viewList)

import Dict exposing (Dict)
import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route
import Timer.Format as Format
import UI.Button as Button
import UI.Choice as Choice
import UI.RowList as RowList
import UI.Screen as Screen
import Workouts.Attempt as Attempt exposing (Attempt, Change)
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


viewList : List Workout -> Html msg
viewList workouts =
    Screen.view "Workouts"
        [ Button.link { label = "Import a workout", href = Route.toHref Route.Import }
        , workouts
            |> List.map (\workout -> { title = workout.name, detail = detail workout, href = Route.toHref (Route.Workout workout.id) })
            |> RowList.links
        ]


detail : Workout -> String
detail workout =
    [ [ Workout.describe workout ]
    , List.map Equipment.name (Workout.equipment workout)
    , case workout.company of
        Solo ->
            []

        WithPartner ->
            [ "With a partner" ]
    ]
        |> List.concat
        |> String.join " · "


viewBriefing : Workout -> Model -> Html Msg
viewBriefing workout model =
    Screen.view workout.name
        [ Html.p [ Attr.class "font-semibold" ] [ Html.text (detail workout) ]
        , Html.div [ Attr.class "flex flex-col gap-8" ]
            (numberedBlocks workout
                |> NonEmpty.toList
                |> List.map (\( number, block ) -> viewBlock (placeOf workout number) (startAttempt workout number block model) model)
            )
        , Button.primary { label = "Start the clock", onPress = StartPressed workout }
        ]


viewBlock : (Exercise -> Place) -> Attempt -> Model -> Html Msg
viewBlock toPlace attempt model =
    let
        { block } =
            attempt

        { format } =
            block.prescription
    in
    Html.section [ Attr.class "flex flex-col gap-3" ]
        [ Html.div [ Attr.class "flex flex-col gap-1" ]
            [ Html.h2 [ Attr.class "text-xl font-bold" ] [ Html.text (Block.kindName block.kind) ]
            , Html.p [ Attr.class "font-medium" ] [ Html.text (Format.describe format) ]
            , Html.p [ Attr.class "text-ink-soft" ] [ Html.text (Format.explain format) ]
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
                        (changeable |> List.map (\( exercise, changes ) -> viewChanges (toPlace exercise) exercise changes model))
                    ]
        ]


viewChanges : Place -> Exercise -> List Change -> Model -> Html Msg
viewChanges place exercise changes model =
    let
        chosen : Maybe Change
        chosen =
            Dict.get place model
    in
    Choice.view
        { title = exercise.name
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
