module Timer.Page exposing (Effect(..), Model, Msg(..), init, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Timer.Format as Format exposing (Format(..))
import UI.Button as Button
import UI.Choice as Choice
import UI.Screen as Screen
import UI.Stepper as Stepper
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor


type alias Model =
    Format


type Msg
    = FormatSet Format
    | StartPressed


type Effect
    = NoEffect
    | StartClock Format


init : Model
init =
    amrap


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        FormatSet format ->
            ( format, NoEffect )

        StartPressed ->
            ( model, StartClock model )


amrap : Format
amrap =
    Amrap { seconds = 12 * 60 }


view : Links Route -> Model -> Html Msg
view links model =
    Screen.viewWithActions [ Button.primary { label = "Start the clock", onPress = StartPressed } ]
        (LinkedText.viewWord links (Word.definition Glossary.timer) "Timer")
        [ Choice.view
            { title = LinkedText.viewWord links (Word.definition Glossary.format) "Format"
            , options =
                [ amrap
                , ForTime { rounds = 1, capSeconds = 15 * 60 }
                , RoundsWithRest { rounds = 5, restSeconds = 90, capSeconds = 15 * 60 }
                , Emom { rounds = 10, everySeconds = 60 }
                , Format.tabata
                ]
                    |> List.map (\format -> { label = Format.name format, chosen = Format.name format == Format.name model, onPress = FormatSet format })
            }
        , Html.p [ Attr.class "text-ink-soft" ] (LinkedText.viewWord links (WordFor.format model) (Format.name model) :: Html.text ". " :: LinkedText.view links (Format.explain model))
        , Html.div [ Attr.class "flex flex-col separated material-card rounded-card px-4" ]
            (viewSettings links model
                ++ [ Html.p [ Attr.class "flex min-h-11 items-center text-ink-soft" ] [ Html.text ("Total " ++ Format.clockTime (Format.totalSeconds model)) ] ]
            )
        ]


viewSettings : Links Route -> Format -> List (Html Msg)
viewSettings links format =
    let
        rounds : (Int -> Format) -> Int -> Html Msg
        rounds =
            stepper { label = "Rounds", shownLabel = LinkedText.viewWord links (Word.definition Glossary.round) "Rounds", step = 1, highest = 99, show = String.fromInt }

        rest : Int -> (Int -> Format) -> Int -> Html Msg
        rest =
            duration "Rest" (LinkedText.viewWord links (Word.definition Glossary.rest) "Rest")

        cap : (Int -> Format) -> Int -> Html Msg
        cap =
            duration "Time cap" (LinkedText.viewWord links (Word.definition Glossary.cap) "Time cap") 60
    in
    case format of
        ForTime settings ->
            [ rounds (\changed -> ForTime { settings | rounds = changed }) settings.rounds
            , cap (\seconds -> ForTime { settings | capSeconds = seconds }) settings.capSeconds
            ]

        Amrap { seconds } ->
            [ duration "Time" (Html.text "Time") 60 (\changed -> Amrap { seconds = changed }) seconds ]

        RoundsWithRest settings ->
            [ rounds (\changed -> RoundsWithRest { settings | rounds = changed }) settings.rounds
            , rest 15 (\seconds -> RoundsWithRest { settings | restSeconds = seconds }) settings.restSeconds
            , cap (\seconds -> RoundsWithRest { settings | capSeconds = seconds }) settings.capSeconds
            ]

        Emom settings ->
            [ rounds (\changed -> Emom { settings | rounds = changed }) settings.rounds
            , duration "Every" (Html.text "Every") 30 (\seconds -> Emom { settings | everySeconds = seconds }) settings.everySeconds
            ]

        Intervals settings ->
            [ rounds (\changed -> Intervals { settings | rounds = changed }) settings.rounds
            , duration "Work" (Html.text "Work") 5 (\seconds -> Intervals { settings | workSeconds = seconds }) settings.workSeconds
            , rest 5 (\seconds -> Intervals { settings | restSeconds = seconds }) settings.restSeconds
            ]


duration : String -> Html Msg -> Int -> (Int -> Format) -> Int -> Html Msg
duration label shownLabel step toFormat value =
    stepper { label = label, shownLabel = shownLabel, step = step, highest = 60 * 60, show = Format.clockTime } toFormat value


stepper : { label : String, shownLabel : Html Msg, step : Int, highest : Int, show : Int -> String } -> (Int -> Format) -> Int -> Html Msg
stepper { label, shownLabel, step, highest, show } toFormat value =
    let
        changeTo : Int -> Maybe Msg
        changeTo changed =
            if changed >= step && changed <= highest then
                Just (FormatSet (toFormat changed))

            else
                Nothing
    in
    Stepper.view
        { label = label
        , shownLabel = shownLabel
        , value = show value
        , less = changeTo (value - step)
        , more = changeTo (value + step)
        }
