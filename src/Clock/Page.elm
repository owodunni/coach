module Clock.Page exposing (Effect(..), Model, Msg(..), State, Subject, isTicking, roundsDone, runBlocks, runTimer, update, view)

import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Segment, Timeline)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Time
import Timer.Format as Format exposing (Format(..))
import UI.Button as Button
import UI.NumberField as NumberField
import UI.RowList as RowList
import Workouts.Attempt exposing (Attempt)
import Workouts.Block as Block
import Workouts.BlockResult as BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription
import Workouts.Score as Score exposing (Measure(..), Score(..))


type alias Model =
    { subject : Subject
    , timeline : Timeline
    , elapsedMillis : Int
    , state : State
    , splits : List Int
    , typed : Maybe Float
    }


{-| What the clock is for. A result is only there for a block that was not skipped.
-}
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
    | LeavePressed


type Effect
    = NoEffect
    | PlayCue Cue
    | Leave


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
        ( Ticked now, WaitingForFirstTick ) ->
            ( { model | state = Running { lastTick = now } }, NoEffect )

        ( Ticked now, Running { lastTick } ) ->
            advance (max 0 (Time.posixToMillis now - Time.posixToMillis lastTick))
                { model | state = Running { lastTick = now } }

        ( PausePressed, _ ) ->
            ( if isTicking model then
                { model | state = Paused }

              else
                model
            , NoEffect
            )

        ( ResumePressed, Paused ) ->
            ( { model | state = WaitingForFirstTick }, NoEffect )

        ( RoundDone, _ ) ->
            countRound model

        ( NumberTyped text, Over ) ->
            ( { model | typed = String.toFloat text |> Maybe.map (max 0) }, NoEffect )

        ( NextBlockPressed, _ ) ->
            ( nextBlock model |> Maybe.map .start |> Maybe.withDefault model, NoEffect )

        ( LeavePressed, _ ) ->
            ( model, Leave )

        _ ->
            ( model, NoEffect )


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
        ByTime { rounds } ->
            if roundsDone model == rounds then
                Time (workedSeconds model)

            else
                StoppedByCap { rounds = roundsDone model, extraReps = extraReps }

        ByRounds ->
            RoundsAndReps { rounds = roundsDone model, extraReps = extraReps }

        ByLoad ->
            model.typed |> Maybe.map HeaviestLoad |> Maybe.withDefault Completed

        ByCompletion ->
            Completed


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
        |> Maybe.map PlayCue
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
    Format.roundCount (formatOf model) |> Maybe.map (\rounds -> rounds - roundsDone model)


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
                Format.roundCount (formatOf model) |> Maybe.withDefault 0


view : Model -> Html Msg
view model =
    case ( model.state, currentSegment model ) of
        ( Over, _ ) ->
            viewOver model

        ( _, Nothing ) ->
            viewOver model

        ( _, Just segment ) ->
            viewSegment segment model


viewSegment : Segment -> Model -> Html Msg
viewSegment segment model =
    screen
        { colours =
            case segment.phase of
                GetReady ->
                    "bg-surface text-ink"

                Work ->
                    "bg-accent text-on-accent"

                Rest ->
                    "bg-rest text-on-rest"
        , title = phaseName segment.phase
        , detail = roundsText model
        , seconds = secondsShown segment model
        }
        [ viewRound (roundsDone model + 1) model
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
                , Button.secondary { label = "Stop", onPress = LeavePressed }
                ]
            ]
        ]


{-| While resting, this is the round to come.
-}
viewRound : Int -> Model -> Html msg
viewRound number model =
    case model.subject of
        SetByHand _ ->
            Html.text ""

        Blocks { current } ->
            Prescription.roundRows number current.block.prescription
                |> List.map (\{ amount, name } -> ( amount, name ))
                |> RowList.amounts


viewOver : Model -> Html Msg
viewOver model =
    screen
        { colours = "bg-surface text-ink"
        , title = overTitle model
        , detail = resultText model
        , seconds = workedSeconds model
        }
        [ viewNumberField model
        , viewSplits model.splits
        , viewResults (resultsSoFar model)
        , Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            (case nextBlock model of
                Nothing ->
                    [ Button.primary { label = "Done", onPress = LeavePressed } ]

                Just _ ->
                    [ viewNextBlock Button.primary model
                    , Button.secondary { label = "Stop", onPress = LeavePressed }
                    ]
            )
        ]


{-| Asks for the part of the score that the clock cannot know.
-}
viewNumberField : Model -> Html Msg
viewNumberField model =
    let
        ask : String -> Html Msg
        ask label =
            NumberField.view { label = label, onInput = NumberTyped }
    in
    case model.subject of
        SetByHand _ ->
            Html.text ""

        Blocks { current } ->
            case Score.measure current.block of
                ByTime { rounds } ->
                    if roundsDone model == rounds then
                        Html.text ""

                    else
                        ask "Extra reps"

                ByRounds ->
                    ask "Extra reps"

                ByLoad ->
                    ask "Heaviest load, kg"

                ByCompletion ->
                    Html.text ""


viewSplits : List Int -> Html msg
viewSplits splits =
    if List.length splits < 2 then
        Html.text ""

    else
        Html.p [ Attr.class "text-center text-ink-soft" ]
            [ Html.text ("Splits: " ++ (splits |> List.map Format.clockTime |> String.join ", ")) ]


viewResults : List BlockResult -> Html msg
viewResults results =
    if List.isEmpty results then
        Html.text ""

    else
        results
            |> List.map (\result -> ( BlockResult.kindName result, BlockResult.describe result ))
            |> RowList.amounts


viewNextBlock : ({ label : String, onPress : Msg } -> Html Msg) -> Model -> Html Msg
viewNextBlock button model =
    case nextBlock model of
        Just { name } ->
            button { label = "Next: " ++ name, onPress = NextBlockPressed }

        Nothing ->
            Html.text ""


screen : { colours : String, title : String, detail : String, seconds : Int } -> List (Html msg) -> Html msg
screen { colours, title, detail, seconds } controls =
    Html.main_
        [ Attr.class "flex min-h-full flex-col items-center justify-between gap-6 px-4 py-8 landscape:flex-row landscape:justify-evenly landscape:py-4"
        , Attr.class colours
        ]
        [ Html.div [ Attr.class "flex grow flex-col items-center justify-evenly gap-4 landscape:grow-0" ]
            [ Html.div [ Attr.class "flex flex-col items-center gap-1", Attr.attribute "role" "status" ]
                [ Html.h1 [ Attr.class "text-4xl font-bold" ] [ Html.text title ]
                , Html.p [ Attr.class "text-2xl" ] [ Html.text detail ]
                ]
            , Html.p
                [ Attr.class "text-[30vw] leading-none font-bold tabular-nums landscape:text-[min(20vw,55vh)]"
                , Attr.attribute "role" "timer"
                ]
                [ Html.text (Format.clockTime seconds) ]
            ]
        , Html.div [ Attr.class "flex w-full max-w-md flex-col items-center gap-6 landscape:max-w-xs" ] controls
        ]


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
    case ( formatOf model, segment.phase ) of
        ( ForTime _, Work ) ->
            workedSeconds model

        ( RoundsWithRest _, Work ) ->
            workedSeconds model

        _ ->
            (segment.endMillis - model.elapsedMillis + 999) // 1000


workedSeconds : Model -> Int
workedSeconds model =
    (model.elapsedMillis - Timeline.getReadyMillis) // 1000


overTitle : Model -> String
overTitle model =
    case Format.roundCount (formatOf model) of
        Just rounds ->
            if roundsDone model == rounds then
                "Well done!"

            else
                "Time cap"

        Nothing ->
            "Well done!"


resultText : Model -> String
resultText model =
    case Format.roundCount (formatOf model) of
        Just rounds ->
            String.fromInt (roundsDone model) ++ " of " ++ String.fromInt rounds ++ " rounds"

        Nothing ->
            roundsDoneText model
