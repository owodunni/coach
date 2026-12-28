module Clock.Page exposing (Effect(..), Model, Msg(..), State, Subject, VideoMoment, VideoState(..), colours, doneBlock, finishedWorkout, hasMoreToSave, needsTicks, notification, roundsDone, runBlocks, runTimer, update, view, viewBar)

import Clock.Notification as Notification exposing (Notification, Reading)
import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Segment, Timeline)
import Exercises.Json
import Exercises.Video as Video exposing (Video)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Html.Keyed as Keyed
import Json.Decode as Decode exposing (Decoder)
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
import Workouts.Results exposing (DoneBlock)
import Workouts.Score as Score exposing (Measure(..), Score(..))
import Workouts.Set as Set
import Workouts.Workout exposing (Workout)


type alias Model =
    { subject : Subject
    , timeline : Timeline
    , startedAt : Maybe Time.Posix
    , elapsedMillis : Int
    , furthestInVideoMillis : Int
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
    | CannotPlay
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
    | VideoMoved VideoMoment
    | VideoFailed


type alias VideoMoment =
    { at : Time.Posix, seconds : Float, state : VideoState }


type VideoState
    = VideoPlaying
    | VideoPaused
    | VideoEnded


type Effect
    = NoEffect
    | PlayCue Cue
    | ReachCue Cue
    | GoBack
    | Stop


runTimer : Format -> Model
runTimer format =
    init (Timeline.fromFormat format) (SetByHand format)


runBlocks : Workout -> NonEmpty Attempt -> Model
runBlocks workout ( first, later ) =
    runBlock workout first later []


{-| A follow-along waits for its video.
-}
runBlock : Workout -> Attempt -> List Attempt -> List BlockResult -> Model
runBlock workout current later results =
    let
        model : Model
        model =
            init (Timeline.fromPrescription current.block.prescription) (Blocks { workout = workout, current = current, later = later, results = results })
    in
    if Format.isFollowAlong (formatOf model) then
        { model | state = Paused }

    else
        model


init : Timeline -> Subject -> Model
init timeline subject =
    { subject = subject
    , timeline = timeline
    , startedAt = Nothing
    , elapsedMillis = 0
    , furthestInVideoMillis = 0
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


needsTicks : Model -> Bool
needsTicks model =
    isTicking model && not (Format.isFollowAlong (formatOf model))


isTicking : Model -> Bool
isTicking model =
    case model.state of
        WaitingForFirstTick ->
            True

        Running _ ->
            True

        Paused ->
            False

        CannotPlay ->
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
    case msg of
        Ticked now ->
            tick now model

        PausePressed ->
            ( pause model, NoEffect )

        ResumePressed ->
            ( resume (\paused -> { paused | state = WaitingForFirstTick }) model, NoEffect )

        RoundDone ->
            countRound model

        NumberTyped text ->
            if model.state == Over then
                ( { model | typed = String.toFloat text |> Maybe.map (max 0) }, NoEffect )

            else
                ( model, NoEffect )

        NextBlockPressed ->
            ( nextBlock model |> Maybe.map .start |> Maybe.withDefault model, NoEffect )

        PausePressedOnPhone at ->
            tick at model |> Tuple.mapFirst pause

        ResumePressedOnPhone at ->
            ( resume (startAt at) model, NoEffect )

        BackPressed ->
            ( model, GoBack )

        StopPressed ->
            ( model, Stop )

        VideoMoved moment ->
            if model.state == Over then
                ( model, NoEffect )

            else
                ( followVideo moment model, NoEffect )

        VideoFailed ->
            if model.state == Over then
                ( model, NoEffect )

            else
                ( { model | state = CannotPlay }, NoEffect )


{-| Only what is paused can go on.
-}
resume : (Model -> Model) -> Model -> Model
resume start model =
    if model.state == Paused then
        start model

    else
        model


tick : Time.Posix -> Model -> ( Model, Effect )
tick now model =
    case model.state of
        WaitingForFirstTick ->
            ( startAt now model, NoEffect )

        Running { lastTick } ->
            advance (max 0 (Time.posixToMillis now - Time.posixToMillis lastTick))
                { model | state = Running { lastTick = now } }

        Paused ->
            ( model, NoEffect )

        CannotPlay ->
            ( model, NoEffect )

        Over ->
            ( model, NoEffect )


{-| You can also move the video yourself, back or ahead. Going back takes nothing from your result.
-}
followVideo : VideoMoment -> Model -> Model
followVideo { at, seconds, state } model =
    let
        end : Int
        end =
            Timeline.durationMillis model.timeline

        elapsed : Int
        elapsed =
            if state == VideoEnded then
                end

            else
                clamp 0 end (round (seconds * 1000))

        moved : Model
        moved =
            startAt at { model | elapsedMillis = elapsed, furthestInVideoMillis = max elapsed model.furthestInVideoMillis }
    in
    if elapsed == end then
        { moved | state = Over }

    else if state == VideoPaused then
        { moved | state = Paused }

    else
        moved


startAt : Time.Posix -> Model -> Model
startAt now model =
    { model | state = Running { lastTick = now }, startedAt = Just (Maybe.withDefault now model.startedAt) }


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
            results ++ (currentResult current model |> Maybe.map List.singleton |> Maybe.withDefault [])


{-| None before the work begins.
-}
currentResult : Attempt -> Model -> Maybe BlockResult
currentResult attempt model =
    if model.state == Over then
        Just { attempt = attempt, score = score model (Score.measure attempt.block) }

    else
        let
            furthest : Model
            furthest =
                { model | elapsedMillis = max model.elapsedMillis model.furthestInVideoMillis }
        in
        if furthest.elapsedMillis > Timeline.workStartsAt model.timeline then
            Just { attempt = attempt, score = StoppedEarly { seconds = secondsSinceStart furthest, rounds = roundsDone model } }

        else
            Nothing


doneBlock : Model -> Maybe DoneBlock
doneBlock model =
    case ( model.subject, model.startedAt ) of
        ( Blocks { workout, current }, Just startedAt ) ->
            currentResult current model
                |> Maybe.map (\result -> { startedAt = startedAt, workout = workout, result = result, splits = model.splits })

        _ ->
            Nothing


{-| From the start of the work, which gives the result its date. Not at every tick, but often enough that little is lost when the app is closed. `Results.tla`
models this.
-}
hasMoreToSave : { before : Model } -> Model -> Bool
hasMoreToSave { before } model =
    let
        minutes : Model -> Int
        minutes =
            secondsSinceStart >> (\seconds -> seconds // 60)
    in
    (doneBlock before == Nothing && doneBlock model /= Nothing)
        || (isTicking before /= isTicking model)
        || (roundsDone before /= roundsDone model)
        || (minutes before /= minutes model)
        || (before.typed /= model.typed)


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
            if isLastRound model then
                ( { counted | state = Over, timeline = Timeline.finish model.elapsedMillis model.timeline }, PlayCue Finished )

            else
                case Format.restAfter (roundsDone counted) (formatOf model) of
                    0 ->
                        ( startNextRound 0 counted, NoEffect )

                    restSeconds ->
                        ( startNextRound restSeconds counted, PlayCue RestNow )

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


isLastRound : Model -> Bool
isLastRound model =
    Format.fixedRoundCount (formatOf model) == Just (roundsDone model + 1)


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


{-| None for a video, which only plays inside Coach.
-}
notification : Maybe Notification -> Model -> Maybe Notification
notification before model =
    if Format.isFollowAlong (formatOf model) then
        Nothing

    else
        clockNotification before model


{-| Until the first tick nobody knows when the timeline began, so it stays what it was.
-}
clockNotification : Maybe Notification -> Model -> Maybe Notification
clockNotification before model =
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

        CannotPlay ->
            Nothing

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
    , detail = setsText segment model ++ roundText segment model |> String.join " · "
    , zero = moment zero
    , countsDown = countsDown
    }


{-| None on a clock without a workout.
-}
setsText : Segment -> Model -> List String
setsText segment model =
    case currentOrNextRound model of
        [] ->
            []

        rows ->
            [ if segment.phase == Rest then
                "Next: " ++ Prescription.describeRound rows

              else
                Prescription.describeRound rows
            ]


viewBar : Model -> Html Msg
viewBar model =
    let
        bar : { title : String, sets : List String, seconds : Int } -> List (Html Msg) -> Html Msg
        bar { title, sets, seconds } controls =
            Html.section [ Attr.class "flex items-center gap-2 material-floating rounded-floating pr-2", colours model, Attr.attribute "aria-label" "Clock" ]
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
    case ( currentSegment model, formatOf model ) of
        ( Nothing, _ ) ->
            bar { title = overTitle model, sets = [], seconds = secondsSinceStart model } []

        ( Just _, FollowAlong _ ) ->
            bar { title = Format.name (formatOf model), sets = [], seconds = secondsSinceStart model } []

        ( Just segment, _ ) ->
            bar
                { title = phaseName segment.phase, sets = setsText segment model, seconds = secondsShown segment model }
                [ if model.state == Paused then
                    Button.icon { label = "Resume", icon = Icon.play, onPress = ResumePressed }

                  else
                    Button.icon { label = "Pause", icon = Icon.pause, onPress = PausePressed }
                ]


{-| Only a clock that is over links to the wiki: a stray tap must not take you away from a running one.
-}
view : Links Route -> Model -> Html Msg
view links model =
    case ( currentSegment model, formatOf model ) of
        ( Nothing, _ ) ->
            viewOver links model

        ( Just _, FollowAlong { video } ) ->
            viewVideo video model

        ( Just segment, _ ) ->
            viewSegment segment model


{-| YouTube allows nothing on top of its player. The key gives the next block a player of its own.
-}
viewVideo : Video -> Model -> Html Msg
viewVideo video model =
    Html.div [ Attr.class "flex min-h-0 flex-1 flex-col" ]
        [ Html.div [ Attr.class "flex min-h-12 shrink-0 items-center gap-1 px-1" ]
            [ Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed }
            , Html.h1 [ Attr.class "min-w-0 flex-1 truncate text-title" ] [ Html.text (nameOf model) ]
            , viewNextBlock Button.quiet model
            , Button.quiet { label = "Stop", onPress = StopPressed }
            ]
        , if model.state == CannotPlay then
            Html.p [ Attr.class "px-4 py-2", Attr.attribute "role" "alert" ] [ Html.text "This video cannot play now. It needs a network, or it is no longer on YouTube." ]

          else
            Html.text ""
        , Keyed.node "div"
            [ Attr.class "flex min-h-0 flex-1" ]
            [ ( String.fromInt (blocksLeft model)
              , Html.node "follow-along"
                    [ Attr.class "flex min-h-0 flex-1"
                    , Attr.title ("Video of " ++ nameOf model)
                    , Attr.attribute "address" (Video.playerAddress video)
                    , Attr.attribute "starts-at" (String.fromInt (secondsSinceStart model))
                    , Events.on "videomoved" (Decode.map VideoMoved (Decode.field "detail" momentDecoder))
                    , Events.on "videofailed" (Decode.succeed VideoFailed)
                    ]
                    []
              )
            ]
        ]


momentDecoder : Decoder VideoMoment
momentDecoder =
    Decode.map3 VideoMoment
        (Decode.field "at" (Decode.map Time.millisToPosix Decode.int))
        (Decode.field "seconds" Decode.float)
        (Decode.field "state"
            (Exercises.Json.oneOf "state of a video" Tuple.first [ ( "playing", VideoPlaying ), ( "paused", VideoPaused ), ( "ended", VideoEnded ) ]
                |> Decode.map Tuple.second
            )
        )


viewSegment : Segment -> Model -> Html Msg
viewSegment segment model =
    screen model
        { title = phaseName segment.phase
        , detail = roundText segment model
        , seconds = secondsShown segment model
        , cap = capText model
        , progress = viewProgress model
        }
        [ viewCurrentOrNextRound segment model
        , Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            [ if canCountRound model then
                Button.secondary
                    { label =
                        if isLastRound model then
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
                , case ( segment.phase == Rest, rows, List.filter ((/=) rows) (twoRoundsToDo model) ) of
                    ( False, [ _ ], [ different ] ) ->
                        Html.p [ Attr.class "text-lead" ] [ Html.text ("Next: " ++ Prescription.describeRound different) ]

                    _ ->
                        Html.text ""
                ]


currentOrNextRound : Model -> List Prescription.Row
currentOrNextRound =
    twoRoundsToDo >> List.head >> Maybe.withDefault []


twoRoundsToDo : Model -> List (List Prescription.Row)
twoRoundsToDo model =
    case model.subject of
        SetByHand _ ->
            []

        Blocks { current } ->
            List.range (roundsDone model + 1) (Format.fixedRoundCount (formatOf model) |> Maybe.withDefault (roundsDone model + 2))
                |> List.take 2
                |> List.map (\number -> Prescription.roundRows number (Attempt.prescriptionToDo current))


viewOver : Links Route -> Model -> Html Msg
viewOver links model =
    screen model
        { title = overTitle model
        , detail = roundsOutOfTotal model
        , seconds = secondsSinceStart model
        , cap = []
        , progress = Html.text ""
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


screen : Model -> { progress : Html Msg, title : String, detail : List String, seconds : Int, cap : List String } -> List (Html Msg) -> Html Msg
screen model { progress, title, detail, seconds, cap } controls =
    let
        viewLines : List String -> List (Html Msg)
        viewLines =
            List.map (\text -> Html.p [ Attr.class "text-center text-clock-rounds tabular-nums" ] [ Html.text text ])
    in
    Html.div
        [ Attr.class "flex flex-1 flex-col" ]
        [ Html.div [ Attr.class "relative flex min-h-12 shrink-0 items-center justify-center px-14" ]
            [ Html.div [ Attr.class "absolute top-0.5 left-1" ]
                [ Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed } ]
            , Html.p [ Attr.class "truncate text-title" ] [ Html.text (nameOf model) ]
            ]
        , progress
        , Html.div [ Attr.class "flex flex-1 flex-col items-center justify-between gap-6 px-4 pt-4 pb-8 lying:flex-row lying:justify-evenly lying:py-2" ]
            [ Html.div [ Attr.class "flex grow flex-col items-center justify-evenly gap-4 lying:grow-0" ]
                [ Html.div [ Attr.class "flex flex-col items-center gap-1", Attr.attribute "role" "status" ]
                    (Html.h1 [ Attr.class "text-clock-phase" ] [ Html.text title ] :: viewLines detail)
                , Html.div [ Attr.class "flex flex-col items-center gap-2" ]
                    (Html.p [ Attr.class "text-clock tabular-nums lying:text-clock-lying", Attr.attribute "role" "timer" ] [ Html.text (Format.clockTime seconds) ]
                        :: viewLines cap
                    )
                ]
            , Html.div [ Attr.class "flex w-full max-w-page flex-col items-center gap-6 lying:max-w-clock-controls" ] controls
            ]
        ]


viewProgress : Model -> Html msg
viewProgress model =
    let
        partDone : Float
        partDone =
            toFloat (millisSinceStart model) / toFloat (Timeline.durationMillis model.timeline - Timeline.workStartsAt model.timeline)
    in
    Html.div [ Attr.class "flex h-1.5 shrink-0 material-progress" ]
        [ Html.div [ Attr.class "material-progress-done", Attr.style "flex-grow" (String.fromFloat partDone) ] [] ]


{-| Main paints all of the window with them, also behind the rail of a tablet.
-}
colours : Model -> Html.Attribute msg
colours model =
    Attr.class
        (case ( currentSegment model |> Maybe.map .phase, Format.isFollowAlong (formatOf model) ) of
            ( Just Work, False ) ->
                "bg-work text-on-work"

            ( Just Rest, False ) ->
                "bg-rest text-on-rest"

            _ ->
                "bg-surface text-ink"
        )


phaseName : Phase -> String
phaseName phase =
    case phase of
        GetReady ->
            "Get ready"

        Work ->
            "Work"

        Rest ->
            "Rest"


blocksLeft : Model -> Int
blocksLeft model =
    case model.subject of
        SetByHand _ ->
            0

        Blocks { later } ->
            List.length later


nameOf : Model -> String
nameOf model =
    case model.subject of
        SetByHand _ ->
            "Timer"

        Blocks { workout } ->
            workout.name


roundText : Segment -> Model -> List String
roundText segment model =
    let
        round : String
        round =
            "Round " ++ String.fromInt (roundsDone model + 1)
    in
    case ( Format.fixedRoundCount (formatOf model), segment.phase ) of
        ( Just 1, _ ) ->
            []

        ( Just rounds, Rest ) ->
            if roundsDone model == rounds then
                []

            else
                [ round ++ " of " ++ String.fromInt rounds ++ " is next" ]

        ( Just rounds, _ ) ->
            [ round ++ " of " ++ String.fromInt rounds ]

        ( Nothing, _ ) ->
            [ round ]


capText : Model -> List String
capText model =
    case formatOf model of
        ForTime { capSeconds } ->
            [ "Cap " ++ Format.clockTime capSeconds ]

        OwnPace { capSeconds } ->
            [ "Total " ++ Format.clockTime (secondsSinceStart model) ++ " · Cap " ++ Format.clockTime capSeconds ]

        Amrap _ ->
            []

        Emom _ ->
            []

        Intervals _ ->
            []

        FollowAlong _ ->
            []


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
            { zero = Timeline.workStartsAt model.timeline, countsDown = False }

        ( OwnPace _, Work ) ->
            { zero = segment.startMillis, countsDown = False }

        _ ->
            { zero = segment.endMillis, countsDown = True }


secondsSinceStart : Model -> Int
secondsSinceStart model =
    millisSinceStart model // 1000


millisSinceStart : Model -> Int
millisSinceStart model =
    max 0 (model.elapsedMillis - Timeline.workStartsAt model.timeline)


overTitle : Model -> String
overTitle model =
    if stoppedByCap model then
        "Time cap"

    else
        "Well done!"


roundsOutOfTotal : Model -> List String
roundsOutOfTotal model =
    case ( Format.fixedRoundCount (formatOf model), roundsDone model ) of
        ( Just 1, _ ) ->
            []

        ( Just rounds, done ) ->
            [ String.fromInt done ++ " of " ++ String.fromInt rounds ++ " rounds" ]

        ( Nothing, 1 ) ->
            [ "1 round done" ]

        ( Nothing, done ) ->
            [ String.fromInt done ++ " rounds done" ]
