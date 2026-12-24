module Today.Page exposing (Model, Msg, init, update, view)

import Date exposing (Date)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.Icon as Icon
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block)
import Workouts.Filter exposing (Filter)
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription, Row)
import Workouts.Workout as Workout exposing (Workout)


type alias Model =
    { skipped : Int }


type Msg
    = AnotherPressed


init : Model
init =
    { skipped = 0 }


update : Msg -> Model -> Model
update msg model =
    case msg of
        AnotherPressed ->
            { model | skipped = model.skipped + 1 }


view : Links Route -> Date -> Maybe Filter -> List Workout -> Model -> Html Msg
view links date filter workouts model =
    let
        title : Html Msg
        title =
            LinkedText.viewWord links (Word.definition Glossary.workoutOfTheDay) "Workout of the day"
    in
    case WorkoutOfTheDay.fitting filter workouts of
        [] ->
            Screen.view title
                [ Screen.message (LinkedText.view links "No workout fits. Allow more time or add equipment.") ]

        first :: others ->
            let
                workout : Workout
                workout =
                    WorkoutOfTheDay.choose date model ( first, others )
            in
            Screen.viewWithActions [ Button.link { label = "Start workout", href = Route.toHref (Route.Workout workout.id) } ]
                title
                [ viewWorkout links { hasOthers = not (List.isEmpty others) } workout ]


viewWorkout : Links Route -> { hasOthers : Bool } -> Workout -> Html Msg
viewWorkout links { hasOthers } workout =
    Screen.card
        [ Html.div [ Attr.class "flex items-start justify-between gap-2" ]
            [ Html.div [ Attr.class "flex min-w-0 flex-col" ]
                [ Html.h2 [ Attr.class "text-heading" ] [ Html.text workout.name ]
                , Html.p [ Attr.class "text-ink-soft" ] [ viewDescription links workout ]
                ]
            , if hasOthers then
                Button.secondaryIcon { label = "Another workout", icon = Icon.another, onPress = AnotherPressed }

              else
                Html.text ""
            ]
        , viewBlocks links (Workout.blocks workout)
        ]


viewDescription : Links Route -> Workout -> Html msg
viewDescription links workout =
    case Workout.blocks workout of
        ( { prescription }, [] ) ->
            LinkedText.viewWord links (WordFor.format prescription.format) (Format.describe prescription.format)

        _ ->
            Html.text (Workout.describe workout)


viewBlocks : Links Route -> NonEmpty Block -> Html msg
viewBlocks links blocks =
    case blocks of
        ( only, [] ) ->
            viewPrescription only.prescription

        several ->
            Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList several |> List.map (viewBlock links))


viewBlock : Links Route -> Block -> Html msg
viewBlock links { kind, prescription } =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-strong" ] [ LinkedText.viewWord links (WordFor.kind kind) (Block.kindName kind) ]
        , viewPrescription prescription
        ]


viewPrescription : Prescription -> Html msg
viewPrescription prescription =
    case Prescription.overview prescription of
        EveryRound rows ->
            viewRows rows

        RoundByRound rounds ->
            Html.div [ Attr.class "flex flex-col gap-2" ] (NonEmpty.toList rounds |> List.indexedMap viewNumberedRound)


viewNumberedRound : Int -> List Row -> Html msg
viewNumberedRound index rows =
    Html.div []
        [ Html.p [ Attr.class "text-ink-soft" ] [ Html.text ("Round " ++ String.fromInt (index + 1)) ]
        , viewRows rows
        ]


viewRows : List Row -> Html msg
viewRows =
    List.map
        (\row ->
            { amount = row.amount
            , name = row.exercise.name
            , detail = Prescription.rowDetail row
            , href = Route.toHref (Route.Exercise row.exercise.id)
            }
        )
        >> RowList.amountLinksInCard
