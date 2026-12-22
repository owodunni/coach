module Import.Page exposing (Effect(..), Model, Msg(..), init, update, view)

import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Import.Board as Board
import Timer.Format as Format
import UI.Button as Button
import UI.RowList as RowList
import UI.Screen as Screen
import Workouts.Workout exposing (Workout)


type alias Model =
    { text : String }


type Msg
    = TextTyped String
    | StartPressed Workout


type Effect
    = NoEffect
    | StartClock Workout


init : Model
init =
    { text = "" }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        TextTyped text ->
            ( { model | text = text }, NoEffect )

        StartPressed workout ->
            ( model, StartClock workout )


view : List Exercise -> Model -> Html Msg
view exercises model =
    Screen.view "Import a workout"
        (Html.div [ Attr.class "flex flex-col gap-1" ]
            [ Html.label [ Attr.for "board", Attr.class "font-medium" ] [ Html.text "Paste the workout from your box" ]
            , Html.textarea
                [ Attr.id "board"
                , Attr.rows 8
                , Attr.placeholder "AMRAP 12\n10 burpees\n15 air squats"
                , Attr.value model.text
                , Attr.class "rounded-lg border border-line bg-card p-3 placeholder:text-ink-soft"
                , Events.onInput TextTyped
                ]
                []
            ]
            :: (if String.isEmpty (String.trim model.text) then
                    []

                else
                    viewReading (Board.read exercises model.text)
               )
        )


viewReading : Board.Reading -> List (Html Msg)
viewReading { workout, unread } =
    [ viewUnread unread
    , case workout of
        Just found ->
            Html.section [ Attr.class "flex flex-col gap-4 rounded-xl border border-line bg-card p-5" ]
                [ Html.h2 [ Attr.class "text-xl font-bold" ] [ Html.text (Format.describe found.format) ]
                , RowList.pairs (List.map (\movement -> ( movement.dose, movement.exercise.name )) found.movements)
                , Button.primary { label = "Start the clock", onPress = StartPressed found }
                ]

        Nothing ->
            Screen.message "A workout needs a line such as “AMRAP 12” or “3 rounds for time”, and at least one exercise the app knows."
    ]


viewUnread : List String -> Html msg
viewUnread lines =
    if List.isEmpty lines then
        Html.text ""

    else
        Html.div [ Attr.class "text-problem" ]
            [ Html.p [ Attr.class "font-semibold" ] [ Html.text "Not understood, so left out:" ]
            , Html.ul [ Attr.class "list-disc pl-6" ]
                (List.map (\line -> Html.li [ Attr.class "wrap-anywhere" ] [ Html.text line ]) lines)
            ]
