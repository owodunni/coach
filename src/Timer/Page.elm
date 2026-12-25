module Timer.Page exposing (Effect(..), Model, Msg(..), init, update, view)

import Html exposing (Html)
import Route exposing (Route)
import Timer.Format exposing (Format)
import Timer.FormatField as FormatField
import UI.Button as Button
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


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
    FormatField.amrap


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        FormatSet format ->
            ( format, NoEffect )

        StartPressed ->
            ( model, StartClock model )


view : Links Route -> Model -> Html Msg
view links model =
    Screen.viewWithActions [ Button.primary { label = "Start the clock", onPress = StartPressed } ]
        (LinkedText.viewTitle links (Word.definition Glossary.timer) "Timer")
        (FormatField.view links FormatSet model)
