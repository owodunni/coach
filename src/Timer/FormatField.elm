module Timer.FormatField exposing (amrap, view)

{-| Chooses a format and its numbers, for a timer or a block.
-}

import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import Timer.Format as Format exposing (Format(..))
import UI.Choice as Choice
import UI.Stepper as Stepper
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor


amrap : Format
amrap =
    Amrap { seconds = 12 * 60 }


view : Links Route -> (Format -> msg) -> Format -> List (Html msg)
view links onChange current =
    [ Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.format) "Format"
        , options =
            [ amrap
            , ForTime { rounds = 1, rests = Format.noRest, capSeconds = 15 * 60 }
            , OwnPace { rounds = 5, rests = ( 90, [] ), capSeconds = 15 * 60 }
            , Emom { rounds = 10, everySeconds = 60 }
            , Format.tabata
            ]
                |> List.map (\format -> { label = Format.name format, chosen = Format.name format == Format.name current, onPress = onChange format })
        }
    , Html.p [ Attr.class "text-ink-soft" ] (LinkedText.viewWord links (WordFor.format current) (Format.name current) :: Html.text ". " :: LinkedText.view links (Format.explain current))
    , Html.div [ Attr.class "flex flex-col separated material-card rounded-card px-4" ]
        (viewSettings links onChange current
            ++ [ Html.p [ Attr.class "flex min-h-11 items-center text-ink-soft" ] [ Html.text ("Total " ++ Format.clockTime (Format.totalSeconds current)) ] ]
        )
    ]


viewSettings : Links Route -> (Format -> msg) -> Format -> List (Html msg)
viewSettings links onChange format =
    let
        rounds : (Int -> msg) -> Int -> Html msg
        rounds =
            stepper { label = "Rounds", shownLabel = LinkedText.viewTitle links (Word.definition Glossary.round) "Rounds", step = 1, lowest = 1, highest = 99, show = String.fromInt }

        rest : { label : String, lowest : Int } -> Int -> (Int -> msg) -> Int -> Html msg
        rest { label, lowest } step =
            stepper { label = label, shownLabel = LinkedText.viewTitle links (Word.definition Glossary.rest) label, step = step, lowest = lowest, highest = 60 * 60, show = Format.clockTime }

        restsAfterRounds : (Format.Rests -> msg) -> { settings | rounds : Int, rests : Format.Rests } -> List (Html msg)
        restsAfterRounds onRests settings =
            if settings.rounds == 1 then
                []

            else if Format.haveOneLength settings.rests then
                [ rest { label = "Rest", lowest = 0 } 15 (\seconds -> onRests ( seconds, [] )) (Tuple.first settings.rests) ]

            else
                NonEmpty.toList settings.rests
                    |> List.take (settings.rounds - 1)
                    |> List.indexedMap (\index -> rest { label = "Rest after round " ++ String.fromInt (index + 1), lowest = 0 } 15 (\seconds -> onRests (NonEmpty.updateAt index seconds settings.rests)))

        cap : (Int -> msg) -> Int -> Html msg
        cap =
            duration "Time cap" (LinkedText.viewTitle links (Word.definition Glossary.cap) "Time cap") 60
    in
    case format of
        ForTime settings ->
            rounds (\changed -> onChange (ForTime { settings | rounds = changed })) settings.rounds
                :: restsAfterRounds (\rests -> onChange (ForTime { settings | rests = rests })) settings
                ++ [ cap (\seconds -> onChange (ForTime { settings | capSeconds = seconds })) settings.capSeconds ]

        Amrap { seconds } ->
            [ duration "Time" (Html.text "Time") 60 (\changed -> onChange (Amrap { seconds = changed })) seconds ]

        OwnPace settings ->
            rounds (\changed -> onChange (OwnPace { settings | rounds = changed })) settings.rounds
                :: restsAfterRounds (\rests -> onChange (OwnPace { settings | rests = rests })) settings
                ++ [ cap (\seconds -> onChange (OwnPace { settings | capSeconds = seconds })) settings.capSeconds ]

        Emom settings ->
            [ rounds (\changed -> onChange (Emom { settings | rounds = changed })) settings.rounds
            , duration "Every" (Html.text "Every") 30 (\seconds -> onChange (Emom { settings | everySeconds = seconds })) settings.everySeconds
            ]

        Intervals settings ->
            [ rounds (\changed -> onChange (Intervals { settings | rounds = changed })) settings.rounds
            , duration "Work" (Html.text "Work") 5 (\seconds -> onChange (Intervals { settings | workSeconds = seconds })) settings.workSeconds
            , rest { label = "Rest", lowest = 5 } 5 (\seconds -> onChange (Intervals { settings | restSeconds = seconds })) settings.restSeconds
            ]


duration : String -> Html msg -> Int -> (Int -> msg) -> Int -> Html msg
duration label shownLabel step toMsg value =
    stepper { label = label, shownLabel = shownLabel, step = step, lowest = step, highest = 60 * 60, show = Format.clockTime } toMsg value


stepper : { label : String, shownLabel : Html msg, step : Int, lowest : Int, highest : Int, show : Int -> String } -> (Int -> msg) -> Int -> Html msg
stepper { label, shownLabel, step, lowest, highest, show } toMsg value =
    let
        changeTo : Int -> Maybe msg
        changeTo changed =
            if changed >= lowest && changed <= highest then
                Just (toMsg changed)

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
