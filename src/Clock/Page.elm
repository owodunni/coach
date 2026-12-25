module Clock.Page exposing (Effect(..), Model, Msg(..), State, Subject, finishedWorkout, isTicking, notification, roundsDone, runBlocks, runTimer, update, view, viewBar)

import Clock.Notification as Notification exposing (Notification, Reading)
import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Segment, Timeline)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Time
import Timer.Format as Format exposing (Format(..))
import UI.Button as Button
import UI.Icon as Icon
import UI.NumberField as NumberField
import UI.RowList as RowList
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.WordFor as WordFor
import Workouts.Attempt as Attempt exposing (Attempt)
import Workouts.Block as Block
import Workouts.BlockResult as BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription
import Workouts.Score as Score exposing (Measure(..), Score(..))
import Workouts.Set as Set
import Workouts.Workout exposing (Workout)


type alias Model =
    { subject : Subject
    , timeline : Timeline
    , elapsedMillis : Int
    , state : State
    , splits : List Int
    , typed : Maybe Float
    }


type Subject
    = SetByHand Format
    | Blocks { workout : Workout, current : Attempt, later : List Attempt, results : List BlockResult }


type State
    = WaitingForFirstTick
    | Running { lastTick : Time.Posix }
    | Paused
    | Over


type Msg
    = Ticked Time.Posix
    | PausePressed
    | ResumePressed
    | RoundDone
    | NumberTyped String
    | NextBlockPressed
    | PausePressedOnPhone Time.Posix
    | ResumePressedOnPhone Time.Posix
    | BackPressed
    | StopPressed


type Effect
    = NoEffect
    | PlayCue Cue
    | ReachCue Cue
    | GoBack
    | Stop


runTimer : Format -> Model
runTimer format =
    init format (SetByHand format)


runBlocks : Workout -> NonEmpty Attempt -> Model
runBlocks workout ( first, later ) =
    runBlock workout first later []


runBlock : Workout -> Attempt -> List Attempt -> List BlockResult -> Model
runBlock workout current later results =
    init current.block.prescription.format (Blocks { workout = workout, current = current, later = later, results = results })


init : Format -> Subject -> Model
init format subject =
    { subject = subject
    , timeline = Timeline.fromFormat format
    , elapsedMillis = 0
    , state = WaitingForFirstTick
    , splits = []
    , typed = Nothing
    }


formatOf : Model -> Format
formatOf model =
    case model.subject of
        SetByHand format ->
            format

        Blocks { current } ->
            current.block.prescription.format


isTicking : Model -> Bool
isTicking model =
    case model.state of
        WaitingForFirstTick ->
            True

        Running _ ->
            True

        Paused ->
            False

        Over ->
            False


finishedWorkout : Model -> Maybe Workout
finishedWorkout model =
    case ( model.state, model.subject ) of
        ( Over, Blocks { workout, later } ) ->
            if List.isEmpty later then
                Just workout

            else
                Nothing

        _ ->
            Nothing


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case ( msg, model.state ) of
        ( Ticked now, _ ) ->
            tick now model

        ( PausePressed, _ ) ->
            ( pause model, NoEffect )

        ( ResumePressed, Paused ) ->
            ( { model | state = WaitingForFirstTick }, NoEffect )

        ( RoundDone, _ ) ->
            countRound model

        ( NumberTyped text, Over ) ->
            ( { model | typed = String.toFloat text |> Maybe.map (max 0) }, NoEffect )

        ( NextBlockPressed, _ ) ->
            ( nextBlock model |> Maybe.map .start |> Maybe.withDefault model, NoEffect )

        ( PausePressedOnPhone at, _ ) ->
            tick at model |> Tuple.mapFirst pause

        ( ResumePressedOnPhone at, Paused ) ->
            ( { model | state = Running { lastTick = at } }, NoEffect )

        ( BackPressed, _ ) ->
            ( model, GoBack )

        ( StopPressed, _ ) ->
            ( model, Stop )

        _ ->
            ( model, NoEffect )


tick : Time.Posix -> Model -> ( Model, Effect )
tick now model =
    case model.state of
        WaitingForFirstTick ->
            ( { model | state = Running { lastTick = now } }, NoEffect )

        Running { lastTick } ->
            advance (max 0 (Time.posixToMillis now - Time.posixToMillis lastTick))
                { model | state = Running { lastTick = now } }

        Paused ->
            ( model, NoEffect )

        Over ->
            ( model, NoEffect )


pause : Model -> Model
pause model =
    if isTicking model then
        { model | state = Paused }

    else
        model


{-| Not while the clock runs, so that a stray tap cannot end a block.
-}
nextBlock : Model -> Maybe { name : String, start : Model }
nextBlock model =
    case ( isTicking model, model.subject ) of
        ( False, Blocks { workout, later } ) ->
            case later of
                next :: others ->
                    Just { name = Block.kindName next.block.kind, start = runBlock workout next others (resultsSoFar model) }

                [] ->
                    Nothing

        _ ->
            Nothing


resultsSoFar : Model -> List BlockResult
resultsSoFar model =
    case model.subject of
        SetByHand _ ->
            []

        Blocks { current, results } ->
            if model.state == Over then
                results ++ [ { attempt = current, score = score model (Score.measure current.block) } ]

            else
                results


score : Model -> Measure -> Score
score model measure =
    let
        extraReps : Int
        extraReps =
            model.typed |> Maybe.map floor |> Maybe.withDefault 0
    in
    case measure of
        ByTime ->
            if stoppedByCap model then
                StoppedByCap { rounds = roundsDone model, extraReps = extraReps }

            else
                Time (secondsSinceStart model)

        ByRounds ->
            RoundsAndReps { rounds = roundsDone model, extraReps = extraReps }

        ByFinishing ->
            if stoppedByCap model then
                StoppedByCap { rounds = roundsDone model, extraReps = extraReps }

            else
                Completed

        ByLoad { withoutLoad } ->
            case model.typed of
                Just load ->
                    HeaviestLoad load

                Nothing ->
                    score model withoutLoad

        ByCompletion ->
            Completed


stoppedByCap : Model -> Bool
stoppedByCap model =
    case Format.fixedRoundCount (formatOf model) of
        Just rounds ->
            roundsDone model < rounds

        Nothing ->
            False


advance : Int -> Model -> ( Model, Effect )
advance passedMillis model =
    let
        end : Int
        end =
            Timeline.durationMillis model.timeline

        elapsed : Int
        elapsed =
            min end (model.elapsedMillis + passedMillis)
    in
    ( if elapsed == end then
        { model | elapsedMillis = elapsed, state = Over }

      else
        { model | elapsedMillis = elapsed }
    , Timeline.latestCueBetween model.elapsedMillis elapsed model.timeline
        |> Maybe.map ReachCue
        |> Maybe.withDefault NoEffect
    )


countRound : Model -> ( Model, Effect )
countRound model =
    case ( canCountRound model, currentSegment model ) of
        ( True, Just segment ) ->
            let
                counted : Model
                counted =
                    { model | splits = model.splits ++ [ (model.elapsedMillis - segment.startMillis) // 1000 ] }
            in
            if roundsLeftIncludingCurrent model == Just 1 then
                ( { counted | state = Over, timeline = Timeline.finish model.elapsedMillis model.timeline }, PlayCue Finished )

            else
                case formatOf model of
                    RoundsWithRest { restSeconds } ->
                        ( startNextRound restSeconds counted, PlayCue RestNow )

                    _ ->
                        ( startNextRound 0 counted, NoEffect )

        _ ->
            ( model, NoEffect )


startNextRound : Int -> Model -> Model
startNextRound restSeconds model =
    { model | timeline = Timeline.endRound { atMillis = model.elapsedMillis, restSeconds = restSeconds } model.timeline }


canCountRound : Model -> Bool
canCountRound model =
    isTicking model
        && (currentSegment model |> Maybe.map .phase |> (==) (Just Work))
        && Format.athleteEndsRounds (formatOf model)


currentSegment : Model -> Maybe Segment
currentSegment model =
    Timeline.segmentAt model.elapsedMillis model.timeline


roundsLeftIncludingCurrent : Model -> Maybe Int
roundsLeftIncludingCurrent model =
    Format.fixedRoundCount (formatOf model) |> Maybe.map (\rounds -> rounds - roundsDone model)


roundsDone : Model -> Int
roundsDone model =
    if Format.athleteEndsRounds (formatOf model) then
        List.length model.splits

    else
        case currentSegment model of
            Just segment ->
                if segment.phase == Rest then
                    segment.round

                else
                    segment.round - 1

            Nothing ->
                Format.fixedRoundCount (formatOf model) |> Maybe.withDefault 0


{-| Until the first tick nobody knows when the timeline began, so it stays what it was.
-}
notification : Maybe Notification -> Model -> Maybe Notification
notification before model =
    case model.state of
        WaitingForFirstTick ->
            before

        Running { lastTick } ->
            let
                moment : Int -> Time.Posix
                moment millis =
                    Time.millisToPosix (Time.posixToMillis lastTick - model.elapsedMillis + millis)
            in
            Just
                (Notification.Ticking
                    { readings = Timeline.segments model.timeline |> List.map (\segment -> reading moment segment { model | elapsedMillis = segment.startMillis })
                    , cues = Timeline.cues model.timeline |> List.map (Tuple.mapFirst moment)
                    , endsAt = moment (Timeline.durationMillis model.timeline)
                    }
                )

        Paused ->
            currentSegment model
                |> Maybe.map (\segment -> reading Time.millisToPosix segment model)
                |> Maybe.map (\standing -> Notification.Paused { standing | title = "Paused · " ++ standing.title })

        Over ->
            Nothing


reading : (Int -> Time.Posix) -> Segment -> Model -> Reading
reading moment segment model =
    let
        { zero, countsDown } =
            count segment model
    in
    { from = moment model.elapsedMillis
    , phase = segment.phase
    , title = phaseName segment.phase
    , detail = setsText segment model ++ List.filterMap identity [ roundText segment model ] |> String.join " · "
    , zero = moment zero
    , countsDown = countsDown
    }


{-| None on a clock without a workout.
-}
setsText : Segment -> Model -> List String
setsText segment model =
    case currentOrNextRound model |> List.map Prescription.describeRow of
        [] ->
            []

        sets ->
            [ if segment.phase == Rest then
                "Next: " ++ String.join ", " sets

              else
                String.join ", " sets
            ]


viewBar : Model -> Html Msg
viewBar model =
    let
        bar : { colours : Html.Attribute Msg, title : String, sets : List String, seconds : Int } -> List (Html Msg) -> Html Msg
        bar { colours, title, sets, seconds } controls =
            Html.section [ Attr.class "flex items-center gap-2 material-floating rounded-floating pr-2", colours, Attr.attribute "aria-label" "Clock" ]
                (Html.a [ Attr.href (Route.toHref Route.Clock), Attr.class "flex min-h-tab flex-1 items-center justify-between gap-4 py-2 pl-4" ]
                    [ Html.span [ Attr.class "flex flex-col" ]
                        (Html.span [ Attr.class "text-button" ] [ Html.text title ]
                            :: List.map (\text -> Html.span [ Attr.class "text-detail" ] [ Html.text text ]) sets
                        )
                    , Html.span [ Attr.class "text-button tabular-nums", Attr.attribute "role" "timer" ] [ Html.text (Format.clockTime seconds) ]
                    ]
                    :: controls
                )
    in
    case currentSegment model of
        Nothing ->
            bar { colours = overColours, title = overTitle model, sets = [], seconds = secondsSinceStart model } []

        Just segment ->
            bar
                { colours = phaseColours segment.phase, title = phaseName segment.phase, sets = setsText segment model, seconds = secondsShown segment model }
                [ if model.state == Paused then
                    Button.icon { label = "Resume", icon = Icon.play, onPress = ResumePressed }

                  else
                    Button.icon { label = "Pause", icon = Icon.pause, onPress = PausePressed }
                ]


{-| Only a clock that is over links to the wiki: a stray tap must not take you away from a running one.
-}
view : Links Route -> Model -> Html Msg
view links model =
    case currentSegment model of
        Nothing ->
            viewOver links model

        Just segment ->
            viewSegment segment model


viewSegment : Segment -> Model -> Html Msg
viewSegment segment model =
    screen
        { colours = phaseColours segment.phase
        , title = phaseName segment.phase
        , detail = roundText segment model
        , seconds = secondsShown segment model
        , cap = capText segment model
        , name = nameOf model
        , progress = Just (partOfTimePassed model)
        }
        [ viewCurrentOrNextRound segment model
        , Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            [ if canCountRound model then
                Button.secondary
                    { label =
                        if roundsLeftIncludingCurrent model == Just 1 then
                            "Finish"

                        else
                            "Round done"
                    , onPress = RoundDone
                    }

              else
                viewNextBlock Button.secondary model
            , Html.div [ Attr.class "grid grid-cols-2 gap-3" ]
                [ if model.state == Paused then
                    Button.secondary { label = "Resume", onPress = ResumePressed }

                  else
                    Button.secondary { label = "Pause", onPress = PausePressed }
                , Button.secondary { label = "Stop", onPress = StopPressed }
                ]
            ]
        ]


viewCurrentOrNextRound : Segment -> Model -> Html msg
viewCurrentOrNextRound segment model =
    case currentOrNextRound model of
        [] ->
            Html.text ""

        rows ->
            Html.div [ Attr.class "flex flex-col gap-1" ]
                [ if segment.phase == Rest then
                    Html.p [ Attr.class "text-lead" ] [ Html.text "Next" ]

                  else
                    Html.text ""
                , rows
                    |> List.map (\row -> { label = Html.text (Prescription.amountWithLoad row), content = [ Html.text (Set.name row) ] })
                    |> RowList.labelled
                        (if List.length rows < 5 then
                            Attr.class "text-clock-sets"

                         else
                            Attr.class "text-clock-many-sets"
                        )
                ]


currentOrNextRound : Model -> List Prescription.Row
currentOrNextRound model =
    case model.subject of
        SetByHand _ ->
            []

        Blocks { current } ->
            Prescription.roundRows (roundsDone model + 1) (Attempt.prescriptionToDo current)


viewOver : Links Route -> Model -> Html Msg
viewOver links model =
    screen
        { colours = overColours
        , title = overTitle model
        , detail = roundsOutOfTotal model
        , seconds = secondsSinceStart model
        , cap = Nothing
        , name = nameOf model
        , progress = Nothing
        }
        [ viewMissingPartOfScore model
        , viewSplits links model.splits
        , viewResults links (resultsSoFar model)
        , Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            (case nextBlock model of
                Nothing ->
                    [ Button.primary { label = "Done", onPress = StopPressed } ]

                Just _ ->
                    [ viewNextBlock Button.primary model
                    , Html.div [ Attr.class "text-center" ] [ Button.quiet { label = "End workout", onPress = StopPressed } ]
                    ]
            )
        ]


viewMissingPartOfScore : Model -> Html Msg
viewMissingPartOfScore model =
    let
        ask : String -> Html Msg
        ask label =
            NumberField.view { label = label, startsAs = model.typed |> Maybe.map String.fromFloat |> Maybe.withDefault "", onInput = NumberTyped }
    in
    case model.subject of
        SetByHand _ ->
            Html.text ""

        Blocks { current } ->
            let
                askExtraRepsAtCap : Html Msg
                askExtraRepsAtCap =
                    if stoppedByCap model then
                        ask "Extra reps"

                    else
                        Html.text ""
            in
            case Score.measure current.block of
                ByTime ->
                    askExtraRepsAtCap

                ByFinishing ->
                    askExtraRepsAtCap

                ByRounds ->
                    ask "Extra reps"

                ByLoad _ ->
                    ask "Heaviest load, kg"

                ByCompletion ->
                    Html.text ""


viewSplits : Links Route -> List Int -> Html msg
viewSplits links splits =
    if List.length splits < 2 then
        Html.text ""

    else
        Html.p [ Attr.class "text-center text-ink-soft" ]
            (LinkedText.view links ("Splits: " ++ (splits |> List.map Format.clockTime |> String.join ", ")))


viewResults : Links Route -> List BlockResult -> Html msg
viewResults links results =
    if List.isEmpty results then
        Html.text ""

    else
        results
            |> List.map
                (\result ->
                    { label = LinkedText.viewWord links (WordFor.kind result.attempt.block.kind) (BlockResult.kindName result)
                    , content = LinkedText.view links (BlockResult.describe result)
                    }
                )
            |> RowList.labelled (Attr.class "text-lead")


viewNextBlock : ({ label : String, onPress : Msg } -> Html Msg) -> Model -> Html Msg
viewNextBlock button model =
    case nextBlock model of
        Just { name } ->
            button { label = "Next: " ++ name, onPress = NextBlockPressed }

        Nothing ->
            Html.text ""


type alias Screen =
    { colours : Html.Attribute Msg
    , name : String
    , progress : Maybe Float
    , title : String
    , detail : Maybe String
    , seconds : Int
    , cap : Maybe String
    }


screen : Screen -> List (Html Msg) -> Html Msg
screen { colours, name, progress, title, detail, seconds, cap } controls =
    let
        viewLine : Maybe String -> Html Msg
        viewLine =
            Maybe.map (\text -> Html.p [ Attr.class "text-center text-clock-rounds tabular-nums" ] [ Html.text text ]) >> Maybe.withDefault (Html.text "")
    in
    Html.main_
        [ Attr.class "fixed inset-0 flex flex-col overflow-y-auto safe-area"
        , colours
        ]
        [ Html.div [ Attr.class "relative flex min-h-12 shrink-0 items-center justify-center px-14" ]
            [ Html.div [ Attr.class "absolute top-0.5 left-1" ]
                [ Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed } ]
            , Html.p [ Attr.class "truncate text-title" ] [ Html.text name ]
            ]
        , progress |> Maybe.map viewProgress |> Maybe.withDefault (Html.text "")
        , Html.div [ Attr.class "flex flex-1 flex-col items-center justify-between gap-6 px-4 pt-4 pb-8 landscape:flex-row landscape:justify-evenly landscape:py-2" ]
            [ Html.div [ Attr.class "flex grow flex-col items-center justify-evenly gap-4 landscape:grow-0" ]
                [ Html.div [ Attr.class "flex flex-col items-center gap-1", Attr.attribute "role" "status" ]
                    [ Html.h1 [ Attr.class "text-clock-phase" ] [ Html.text title ]
                    , viewLine detail
                    ]
                , Html.div [ Attr.class "flex flex-col items-center gap-2" ]
                    [ Html.p
                        [ Attr.class "text-clock tabular-nums"
                        , Attr.attribute "role" "timer"
                        ]
                        [ Html.text (Format.clockTime seconds) ]
                    , viewLine cap
                    ]
                ]
            , Html.div [ Attr.class "flex w-full max-w-page flex-col items-center gap-6 landscape:max-w-clock-controls" ] controls
            ]
        ]


{-| The time says the same to a screen reader.
-}
viewProgress : Float -> Html msg
viewProgress done =
    Html.div [ Attr.class "flex h-1.5 shrink-0 material-progress", Attr.attribute "aria-hidden" "true" ]
        [ Html.div [ Attr.class "material-progress-done", Attr.style "flex-grow" (String.fromFloat done) ] []
        , Html.div [ Attr.style "flex-grow" (String.fromFloat (1 - done)) ] []
        ]


phaseColours : Phase -> Html.Attribute msg
phaseColours phase =
    case phase of
        GetReady ->
            Attr.class "bg-surface text-ink"

        Work ->
            Attr.class "bg-work text-on-work"

        Rest ->
            Attr.class "bg-rest text-on-rest"


overColours : Html.Attribute msg
overColours =
    Attr.class "bg-surface text-ink"


phaseName : Phase -> String
phaseName phase =
    case phase of
        GetReady ->
            "Get ready"

        Work ->
            "Work"

        Rest ->
            "Rest"


nameOf : Model -> String
nameOf model =
    case model.subject of
        SetByHand _ ->
            "Timer"

        Blocks { workout } ->
            workout.name


{-| Nothing when there is only one round.
-}
roundText : Segment -> Model -> Maybe String
roundText segment model =
    let
        round : String
        round =
            "Round " ++ String.fromInt (roundsDone model + 1)
    in
    case Format.fixedRoundCount (formatOf model) of
        Just 1 ->
            Nothing

        Just rounds ->
            Just
                (round
                    ++ " of "
                    ++ String.fromInt rounds
                    ++ (if segment.phase == Rest then
                            " is next"

                        else
                            ""
                       )
                )

        Nothing ->
            Just round


capText : Segment -> Model -> Maybe String
capText segment model =
    case formatOf model of
        ForTime { capSeconds } ->
            Just ("Cap " ++ Format.clockTime capSeconds)

        RoundsWithRest { capSeconds } ->
            Just
                ((if segment.phase == Work then
                    "Total " ++ Format.clockTime (secondsSinceStart model) ++ " · "

                  else
                    ""
                 )
                    ++ "Cap "
                    ++ Format.clockTime capSeconds
                )

        Amrap _ ->
            Nothing

        Emom _ ->
            Nothing

        Intervals _ ->
            Nothing


{-| From 0 to 1, without the time to get ready.
-}
partOfTimePassed : Model -> Float
partOfTimePassed model =
    toFloat (max 0 (model.elapsedMillis - Timeline.getReadyMillis))
        / toFloat (Timeline.durationMillis model.timeline - Timeline.getReadyMillis)


roundsDoneText : Model -> String
roundsDoneText model =
    if roundsDone model == 1 then
        "1 round done"

    else
        String.fromInt (roundsDone model) ++ " rounds done"


secondsShown : Segment -> Model -> Int
secondsShown segment model =
    let
        { zero, countsDown } =
            count segment model
    in
    if countsDown then
        (zero - model.elapsedMillis + 999) // 1000

    else
        (model.elapsedMillis - zero) // 1000


count : Segment -> Model -> { zero : Int, countsDown : Bool }
count segment model =
    case ( formatOf model, segment.phase ) of
        ( ForTime _, Work ) ->
            { zero = Timeline.getReadyMillis, countsDown = False }

        ( RoundsWithRest _, Work ) ->
            { zero = segment.startMillis, countsDown = False }

        _ ->
            { zero = segment.endMillis, countsDown = True }


secondsSinceStart : Model -> Int
secondsSinceStart model =
    (model.elapsedMillis - Timeline.getReadyMillis) // 1000


overTitle : Model -> String
overTitle model =
    if stoppedByCap model then
        "Time cap"

    else
        "Well done!"


{-| Nothing when there was only one round.
-}
roundsOutOfTotal : Model -> Maybe String
roundsOutOfTotal model =
    case Format.fixedRoundCount (formatOf model) of
        Just 1 ->
            Nothing

        Just rounds ->
            Just (String.fromInt (roundsDone model) ++ " of " ++ String.fromInt rounds ++ " rounds")

        Nothing ->
            Just (roundsDoneText model)
