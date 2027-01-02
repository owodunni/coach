module Timer.FormatField exposing (amrap, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Timer.Format as Format exposing (CappedRounds, Format(..), TimedRounds(..))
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
        { title = LinkedText.viewTitleOf links (Word.definition Glossary.format)
        , options =
            [ amrap
            , ForTime { rounds = 1, rests = Format.noRest, capSeconds = 15 * 60 }
            , OwnPace EndedByAthlete { rounds = 5, rests = ( 90, [] ), capSeconds = 15 * 60 }
            , Emom { rounds = 10, everySeconds = 60 }
            , Format.tabata
            ]
                |> List.map (\format -> { label = Format.name format, chosen = Format.name format == nameOfChoice current, onPress = onChange format })
        }
    , Html.p [ Attr.class "text-ink-soft" ] (LinkedText.viewWord links (WordFor.format current) (Format.name current) :: Html.text ". " :: LinkedText.view links (Format.explain current))
    , Html.div [ Attr.class "flex flex-col separated material-card rounded-card px-4" ]
        (viewSettings links onChange current
            ++ [ Html.p [ Attr.class "flex min-h-11 items-center text-ink-soft" ] [ Html.text ("Total " ++ Format.clockTime (Format.totalSeconds current)) ] ]
        )
    ]


{-| An AMRAP gets its rests from a setting. Only an AMRAP has no fixed number of rounds.
-}
nameOfChoice : Format -> String
nameOfChoice format =
    if Format.fixedRoundCount format == Nothing then
        Format.name amrap

    else
        Format.name format


viewSettings : Links Route -> (Format -> msg) -> Format -> List (Html msg)
viewSettings links onChange format =
    let
        rounds : (Int -> msg) -> Int -> Html msg
        rounds =
            stepper { label = "Rounds", shownLabel = LinkedText.viewTitle links (Word.definition Glossary.round) "Rounds", step = 1, lowest = 1, highest = 99, show = String.fromInt }

        rest : { label : String, lowest : Int } -> Int -> (Int -> msg) -> Int -> Html msg
        rest { label, lowest } step =
            stepper { label = label, shownLabel = LinkedText.viewTitle links (Word.definition Glossary.rest) label, step = step, lowest = lowest, highest = 60 * 60, show = Format.clockTime }

        times : (Int -> msg) -> Int -> Html msg
        times =
            stepper { label = "Times", shownLabel = Html.text "Times", step = 1, lowest = 1, highest = 99, show = String.fromInt }

        amrapWithRest : { times : Int, workSeconds : Int, restSeconds : Int } -> msg
        amrapWithRest settings =
            onChange
                (if settings.times == 1 then
                    Amrap { seconds = settings.workSeconds }

                 else
                    AmrapWithRest settings
                )

        cappedRounds : (CappedRounds -> Format) -> CappedRounds -> List (Html msg)
        cappedRounds toFormat settings =
            let
                change : CappedRounds -> msg
                change =
                    toFormat >> onChange
            in
            rounds (\changed -> change { settings | rounds = changed }) settings.rounds
                :: viewRests (\rests -> change { settings | rests = rests }) settings
                ++ [ duration "Time cap" (LinkedText.viewTitle links (Word.definition Glossary.cap) "Time cap") 60 (\seconds -> change { settings | capSeconds = seconds }) settings.capSeconds ]

        viewRests : (Format.Rests -> msg) -> CappedRounds -> List (Html msg)
        viewRests onRests settings =
            if settings.rounds == 1 then
                []

            else
                [ rest { label = "Rest", lowest = 0 } 15 (\seconds -> onRests ( seconds, [] )) (Tuple.first settings.rests) ]
    in
    case format of
        ForTime settings ->
            cappedRounds ForTime settings

        Amrap { seconds } ->
            [ duration "Time" (Html.text "Time") 60 (\changed -> onChange (Amrap { seconds = changed })) seconds
            , times (\changed -> amrapWithRest { times = changed, workSeconds = seconds, restSeconds = 60 }) 1
            ]

        AmrapWithRest settings ->
            [ duration "Time" (Html.text "Time") 30 (\seconds -> amrapWithRest { settings | workSeconds = seconds }) settings.workSeconds
            , times (\changed -> amrapWithRest { settings | times = changed }) settings.times
            , rest { label = "Rest", lowest = 15 } 15 (\seconds -> amrapWithRest { settings | restSeconds = seconds }) settings.restSeconds
            ]

        OwnPace timedRounds settings ->
            cappedRounds (OwnPace timedRounds) settings

        Emom settings ->
            [ rounds (\changed -> onChange (Emom { settings | rounds = changed })) settings.rounds
            , duration "Every" (Html.text "Every") 30 (\seconds -> onChange (Emom { settings | everySeconds = seconds })) settings.everySeconds
            ]

        Intervals settings ->
            [ rounds (\changed -> onChange (Intervals { settings | rounds = changed })) settings.rounds
            , duration "Work" (Html.text "Work") 5 (\seconds -> onChange (Intervals { settings | workSeconds = seconds })) settings.workSeconds
            , rest { label = "Rest", lowest = 5 } 5 (\seconds -> onChange (Intervals { settings | restSeconds = seconds })) settings.restSeconds
            ]

        FollowAlong _ ->
            []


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
