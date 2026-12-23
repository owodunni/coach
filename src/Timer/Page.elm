module Timer.Page exposing (Effect(..), Model, Msg(..), init, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Timer.Format as Format exposing (Format(..))
import UI.Button as Button
import UI.Choice as Choice
import UI.Screen as Screen
import UI.Stepper as Stepper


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


view : Model -> Html Msg
view model =
    Screen.view "Timer"
        [ Choice.view
            { title = "Format"
            , options =
                [ amrap
                , ForTime { rounds = 1, capSeconds = 15 * 60 }
                , RoundsWithRest { rounds = 5, restSeconds = 90, capSeconds = 15 * 60 }
                , Emom { rounds = 10, everySeconds = 60 }
                , Format.tabata
                ]
                    |> List.map (\format -> { label = formatName format, chosen = formatName format == formatName model, onPress = FormatSet format })
            }
        , Html.p [ Attr.class "text-ink-soft" ] [ Html.text (Format.explain model) ]
        , Html.div [ Attr.class "flex flex-col gap-4" ] (viewSettings model)
        , Html.p [] [ Html.text ("Total " ++ Format.clockTime (Format.totalSeconds model)) ]
        , Button.primary { label = "Start the clock", onPress = StartPressed }
        ]


formatName : Format -> String
formatName format =
    case format of
        ForTime _ ->
            "For time"

        Amrap _ ->
            "AMRAP"

        RoundsWithRest _ ->
            "Rounds with rest"

        Emom _ ->
            "EMOM"

        Intervals _ ->
            "Intervals"


viewSettings : Format -> List (Html Msg)
viewSettings format =
    case format of
        ForTime settings ->
            [ count "Rounds" (\rounds -> ForTime { settings | rounds = rounds }) settings.rounds
            , duration "Time cap" 60 (\seconds -> ForTime { settings | capSeconds = seconds }) settings.capSeconds
            ]

        Amrap { seconds } ->
            [ duration "Time" 60 (\changed -> Amrap { seconds = changed }) seconds ]

        RoundsWithRest settings ->
            [ count "Rounds" (\rounds -> RoundsWithRest { settings | rounds = rounds }) settings.rounds
            , duration "Rest" 15 (\seconds -> RoundsWithRest { settings | restSeconds = seconds }) settings.restSeconds
            , duration "Time cap" 60 (\seconds -> RoundsWithRest { settings | capSeconds = seconds }) settings.capSeconds
            ]

        Emom settings ->
            [ count "Rounds" (\rounds -> Emom { settings | rounds = rounds }) settings.rounds
            , duration "Every" 30 (\seconds -> Emom { settings | everySeconds = seconds }) settings.everySeconds
            ]

        Intervals settings ->
            [ count "Rounds" (\rounds -> Intervals { settings | rounds = rounds }) settings.rounds
            , duration "Work" 5 (\seconds -> Intervals { settings | workSeconds = seconds }) settings.workSeconds
            , duration "Rest" 5 (\seconds -> Intervals { settings | restSeconds = seconds }) settings.restSeconds
            ]


count : String -> (Int -> Format) -> Int -> Html Msg
count label toFormat value =
    stepper { label = label, step = 1, highest = 99, show = String.fromInt } toFormat value


duration : String -> Int -> (Int -> Format) -> Int -> Html Msg
duration label step toFormat value =
    stepper { label = label, step = step, highest = 60 * 60, show = Format.clockTime } toFormat value


stepper : { label : String, step : Int, highest : Int, show : Int -> String } -> (Int -> Format) -> Int -> Html Msg
stepper { label, step, highest, show } toFormat value =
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
        , value = show value
        , less = changeTo (value - step)
        , more = changeTo (value + step)
        }
