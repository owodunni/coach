module Clock.Page exposing (Effect(..), Model, Msg(..), State, Subject, isTicking, notification, roundsDone, runBlocks, runTimer, update, view, viewBar)

import Clock.Notification as Notification exposing (Count(..), Notification, Press, Reading)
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
    | Blocks { current : Attempt, later : List Attempt, results : List BlockResult }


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
    | PressedOnPhone Press Time.Posix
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


runBlocks : NonEmpty Attempt -> Model
runBlocks ( first, later ) =
    runBlock first later []


runBlock : Attempt -> List Attempt -> List BlockResult -> Model
runBlock current later results =
    init current.block.prescription.format (Blocks { current = current, later = later, results = results })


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

        ( PressedOnPhone Notification.Pause at, _ ) ->
            tick at model |> Tuple.mapFirst pause

        ( PressedOnPhone Notification.Resume at, Paused ) ->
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
        ( False, Blocks { later } ) ->
            case later of
                next :: others ->
                    Just { name = Block.kindName next.block.kind, start = runBlock next others (resultsSoFar model) }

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


{-| What the phone shows while the clock runs. Until the first tick nobody knows when the timeline began, so it
stays what it was.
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
                    { readings = Timeline.segments model.timeline |> List.map (reading moment model)
                    , cues = Timeline.cues model.timeline |> List.map (Tuple.mapFirst moment)
                    , endsAt = moment (Timeline.durationMillis model.timeline)
                    }
                )

        Paused ->
            currentSegment model
                |> Maybe.map
                    (\segment ->
                        Notification.Paused
                            { title = "Paused"
                            , detail = String.join " · " (phaseName segment.phase :: Format.clockTime (secondsShown segment model) :: setsAndRounds segment model)
                            }
                    )

        Over ->
            Nothing


reading : (Int -> Time.Posix) -> Model -> Segment -> Reading
reading moment model segment =
    { from = moment segment.startMillis
    , title = phaseName segment.phase
    , detail = setsAndRounds segment { model | elapsedMillis = segment.startMillis } |> String.join " · "
    , count =
        case count segment model of
            UpFrom millis ->
                UpFrom (moment millis)

            DownTo millis ->
                DownTo (moment millis)
    }


setsAndRounds : Segment -> Model -> List String
setsAndRounds segment model =
    List.filterMap identity [ setsText segment model, Just (roundsText model) ]


{-| The sets of the round you are in, or of the one that comes after this rest.
-}
setsText : Segment -> Model -> Maybe String
setsText segment model =
    case currentOrNextRound model of
        [] ->
            Nothing

        rows ->
            Just
                ((if segment.phase == Rest then
                    "Next: "

                  else
                    ""
                 )
                    ++ (rows |> List.map Prescription.describeRow |> String.join ", ")
                )


{-| Lies above the tabs on every other screen, so that you can look around while the clock runs.
-}
viewBar : Model -> Html Msg
viewBar model =
    let
        bar : { colours : Html.Attribute Msg, title : String, sets : Maybe String, seconds : Int } -> Html Msg -> Html Msg
        bar { colours, title, sets, seconds } control =
            Html.div [ Attr.class "flex items-center gap-2 pr-2", colours, Attr.attribute "role" "region", Attr.attribute "aria-label" "Clock" ]
                [ Html.a [ Attr.href (Route.toHref Route.Clock), Attr.class "flex min-h-tab flex-1 items-center justify-between gap-4 py-2 pl-4" ]
                    [ Html.span [ Attr.class "flex flex-col" ]
                        [ Html.span [ Attr.class "text-button" ] [ Html.text title ]
                        , sets |> Maybe.map (\text -> Html.span [ Attr.class "text-detail" ] [ Html.text text ]) |> Maybe.withDefault (Html.text "")
                        ]
                    , Html.span [ Attr.class "text-button tabular-nums", Attr.attribute "role" "timer" ] [ Html.text (Format.clockTime seconds) ]
                    ]
                , control
                ]
    in
    case ( model.state, currentSegment model ) of
        ( Over, _ ) ->
            bar { colours = overColours, title = overTitle model, sets = Nothing, seconds = secondsSinceStart model } (Html.text "")

        ( _, Nothing ) ->
            bar { colours = overColours, title = overTitle model, sets = Nothing, seconds = secondsSinceStart model } (Html.text "")

        ( _, Just segment ) ->
            bar
                { colours = phaseColours segment.phase, title = phaseName segment.phase, sets = setsText segment model, seconds = secondsShown segment model }
                (if model.state == Paused then
                    Button.icon { label = "Resume", icon = Icon.play, onPress = ResumePressed }

                 else
                    Button.icon { label = "Pause", icon = Icon.pause, onPress = PausePressed }
                )


{-| Only a clock that is over links to the wiki: a stray tap must not take you away from a running one.
-}
view : Links Route -> Model -> Html Msg
view links model =
    case ( model.state, currentSegment model ) of
        ( Over, _ ) ->
            viewOver links model

        ( _, Nothing ) ->
            viewOver links model

        ( _, Just segment ) ->
            viewSegment segment model


viewSegment : Segment -> Model -> Html Msg
viewSegment segment model =
    screen
        { colours = phaseColours segment.phase
        , title = phaseName segment.phase
        , detail = roundsText model
        , seconds = secondsShown segment model
        }
        [ viewCurrentOrNextRound model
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


viewCurrentOrNextRound : Model -> Html msg
viewCurrentOrNextRound model =
    case currentOrNextRound model of
        [] ->
            Html.text ""

        rows ->
            rows
                |> List.map (\row -> { label = Html.text (Prescription.amountWithLoad row), content = [ Html.text (Set.name row) ] })
                |> RowList.labelled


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
                    , Button.secondary { label = "Stop", onPress = StopPressed }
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
            |> RowList.labelled


viewNextBlock : ({ label : String, onPress : Msg } -> Html Msg) -> Model -> Html Msg
viewNextBlock button model =
    case nextBlock model of
        Just { name } ->
            button { label = "Next: " ++ name, onPress = NextBlockPressed }

        Nothing ->
            Html.text ""


screen : { colours : Html.Attribute Msg, title : String, detail : String, seconds : Int } -> List (Html Msg) -> Html Msg
screen { colours, title, detail, seconds } controls =
    Html.main_
        [ Attr.class "fixed inset-0 overflow-y-auto safe-area"
        , colours
        ]
        [ Html.div [ Attr.class "relative z-10 h-0" ]
            [ Html.div [ Attr.class "absolute top-1 left-1" ]
                [ Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed } ]
            ]
        , Html.div [ Attr.class "flex min-h-full flex-col items-center justify-between gap-6 px-4 py-8 landscape:flex-row landscape:justify-evenly landscape:py-4" ]
            [ Html.div [ Attr.class "flex grow flex-col items-center justify-evenly gap-4 landscape:grow-0" ]
                [ Html.div [ Attr.class "flex flex-col items-center gap-1", Attr.attribute "role" "status" ]
                    [ Html.h1 [ Attr.class "text-clock-phase" ] [ Html.text title ]
                    , Html.p [ Attr.class "text-clock-rounds" ] [ Html.text detail ]
                    ]
                , Html.p
                    [ Attr.class "text-clock tabular-nums"
                    , Attr.attribute "role" "timer"
                    ]
                    [ Html.text (Format.clockTime seconds) ]
                ]
            , Html.div [ Attr.class "flex w-full max-w-page flex-col items-center gap-6 landscape:max-w-clock-controls" ] controls
            ]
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


roundsText : Model -> String
roundsText model =
    case roundsLeftIncludingCurrent model of
        Just 1 ->
            "Last round"

        Just left ->
            String.fromInt left ++ " rounds left"

        Nothing ->
            roundsDoneText model


roundsDoneText : Model -> String
roundsDoneText model =
    if roundsDone model == 1 then
        "1 round done"

    else
        String.fromInt (roundsDone model) ++ " rounds done"


secondsShown : Segment -> Model -> Int
secondsShown segment model =
    case count segment model of
        UpFrom millis ->
            (model.elapsedMillis - millis) // 1000

        DownTo millis ->
            (millis - model.elapsedMillis + 999) // 1000


count : Segment -> Model -> Count Int
count segment model =
    case ( formatOf model, segment.phase ) of
        ( ForTime _, Work ) ->
            UpFrom Timeline.getReadyMillis

        ( RoundsWithRest _, Work ) ->
            UpFrom Timeline.getReadyMillis

        _ ->
            DownTo segment.endMillis


secondsSinceStart : Model -> Int
secondsSinceStart model =
    (model.elapsedMillis - Timeline.getReadyMillis) // 1000


overTitle : Model -> String
overTitle model =
    if stoppedByCap model then
        "Time cap"

    else
        "Well done!"


roundsOutOfTotal : Model -> String
roundsOutOfTotal model =
    case Format.fixedRoundCount (formatOf model) of
        Just rounds ->
            String.fromInt (roundsDone model) ++ " of " ++ String.fromInt rounds ++ " rounds"

        Nothing ->
            roundsDoneText model
