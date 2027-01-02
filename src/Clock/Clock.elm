module Clock.Clock exposing (Clock, State(..), Subject(..), VideoMoment, VideoState(..), askedInScore, blocksLeft, capText, catchUp, countRound, currentOrNextRound, currentSegment, doneBlock, fillIn, finishedWorkout, followVideo, formatOf, hasMoreToSave, interruptsRound, millisSinceStart, nameOf, needsTicks, nextBlock, notification, overTitle, pause, phaseName, resultsSoFar, resume, resumeAt, roundText, roundToEnd, roundsDone, roundsOutOfTotal, runBlocks, runTimer, secondsShown, secondsSinceStart, setsText, stopWithoutVideo, tick, twoRoundsToDo, wouldLoseSomething)

{-| The rules of a clock that runs: of a workout, or set by hand.
-}

import Clock.Notification as Notification exposing (Notification, Reading, RoundToEnd)
import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Segment, Timeline)
import NonEmpty exposing (NonEmpty)
import Time
import Timer.Format as Format exposing (Format(..), TimedRounds(..))
import Workouts.Attempt as Attempt exposing (Attempt)
import Workouts.Block as Block
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription
import Workouts.Results exposing (DoneBlock)
import Workouts.Score as Score exposing (Measure(..), Score(..))
import Workouts.Set exposing (Target(..))
import Workouts.Workout exposing (Workout)


type alias Clock =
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


type alias VideoMoment =
    { at : Time.Posix, seconds : Float, state : VideoState }


type VideoState
    = VideoPlaying
    | VideoPaused
    | VideoEnded


runTimer : Format -> Clock
runTimer format =
    init (Timeline.fromFormat format) (SetByHand format)


runBlocks : Workout -> NonEmpty Attempt -> Clock
runBlocks workout ( first, later ) =
    runBlock workout first later []


{-| A follow-along waits for its video.
-}
runBlock : Workout -> Attempt -> List Attempt -> List BlockResult -> Clock
runBlock workout current later results =
    let
        clock : Clock
        clock =
            init (Timeline.fromPrescription current.block.prescription) (Blocks { workout = workout, current = current, later = later, results = results })
                |> planTimedRounds 1
    in
    if Format.isFollowAlong (formatOf clock) then
        { clock | state = Paused }

    else
        clock


init : Timeline -> Subject -> Clock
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


formatOf : Clock -> Format
formatOf clock =
    case clock.subject of
        SetByHand format ->
            format

        Blocks { current } ->
            current.block.prescription.format


needsTicks : Clock -> Bool
needsTicks clock =
    isTicking clock && not (Format.isFollowAlong (formatOf clock))


isTicking : Clock -> Bool
isTicking clock =
    case clock.state of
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


finishedWorkout : Clock -> Maybe Workout
finishedWorkout clock =
    case ( clock.state, clock.subject ) of
        ( Over, Blocks { workout, later } ) ->
            if List.isEmpty later then
                Just workout

            else
                Nothing

        _ ->
            Nothing


resume : Clock -> Clock
resume =
    ifPaused (\clock -> { clock | state = WaitingForFirstTick })


resumeAt : Time.Posix -> Clock -> Clock
resumeAt now =
    ifPaused (startAt now)


ifPaused : (Clock -> Clock) -> Clock -> Clock
ifPaused goOn clock =
    if clock.state == Paused then
        goOn clock

    else
        clock


{-| The part of the score that only the athlete knows.
-}
fillIn : Maybe Float -> Clock -> Clock
fillIn number clock =
    if clock.state == Over then
        { clock | typed = Maybe.map (max 0) number }

    else
        clock


stopWithoutVideo : Clock -> Clock
stopWithoutVideo clock =
    if clock.state == Over then
        clock

    else
        { clock | state = CannotPlay }


tick : Time.Posix -> Clock -> ( Clock, Maybe Cue )
tick now clock =
    case clock.state of
        WaitingForFirstTick ->
            ( startAt now clock, Nothing )

        Running { lastTick } ->
            advance (max 0 (Time.posixToMillis now - Time.posixToMillis lastTick))
                { clock | state = Running { lastTick = now } }

        Paused ->
            ( clock, Nothing )

        CannotPlay ->
            ( clock, Nothing )

        Over ->
            ( clock, Nothing )


{-| You can also move the video yourself, back or ahead. Going back takes nothing from your result.
-}
followVideo : VideoMoment -> Clock -> Clock
followVideo moment clock =
    if clock.state == Over then
        clock

    else
        moveTo moment clock


moveTo : VideoMoment -> Clock -> Clock
moveTo { at, seconds, state } clock =
    let
        end : Int
        end =
            Timeline.durationMillis clock.timeline

        elapsed : Int
        elapsed =
            if state == VideoEnded then
                end

            else
                clamp 0 end (round (seconds * 1000))

        moved : Clock
        moved =
            startAt at { clock | elapsedMillis = elapsed, furthestInVideoMillis = max elapsed clock.furthestInVideoMillis }
    in
    if elapsed == end then
        { moved | state = Over }

    else if state == VideoPaused then
        { moved | state = Paused }

    else
        moved


startAt : Time.Posix -> Clock -> Clock
startAt now clock =
    { clock | state = Running { lastTick = now }, startedAt = Just (Maybe.withDefault now clock.startedAt) }


pause : Clock -> Clock
pause clock =
    if isTicking clock then
        { clock | state = Paused }

    else
        clock


{-| Not while the clock runs, so that a stray tap cannot end a block.
-}
nextBlock : Clock -> Maybe { name : String, start : Clock }
nextBlock clock =
    case ( isTicking clock, clock.subject ) of
        ( False, Blocks { workout, later } ) ->
            case later of
                next :: others ->
                    Just { name = Block.kindName next.block.kind, start = runBlock workout next others (resultsSoFar clock) }

                [] ->
                    Nothing

        _ ->
            Nothing


resultsSoFar : Clock -> List BlockResult
resultsSoFar clock =
    case clock.subject of
        SetByHand _ ->
            []

        Blocks { current, results } ->
            results ++ (currentResult current clock |> Maybe.map List.singleton |> Maybe.withDefault [])


{-| None before the work begins.
-}
currentResult : Attempt -> Clock -> Maybe BlockResult
currentResult attempt clock =
    if clock.state == Over then
        Just { attempt = attempt, score = score clock (Score.measure (Attempt.blockToDo attempt)) }

    else if hasBegunWork clock then
        Just { attempt = attempt, score = StoppedEarly { seconds = secondsSinceStart { clock | elapsedMillis = furthestMillis clock }, rounds = roundsDone clock } }

    else
        Nothing


hasBegunWork : Clock -> Bool
hasBegunWork clock =
    furthestMillis clock > Timeline.workStartsAt clock.timeline


furthestMillis : Clock -> Int
furthestMillis clock =
    max clock.elapsedMillis clock.furthestInVideoMillis


doneBlock : Clock -> Maybe DoneBlock
doneBlock clock =
    case ( clock.subject, clock.startedAt ) of
        ( Blocks { workout, current }, Just startedAt ) ->
            currentResult current clock
                |> Maybe.map (\result -> { startedAt = startedAt, workout = workout, result = result, splits = clock.splits })

        _ ->
            Nothing


{-| From the start of the work, which gives the result its date. Not at every tick, but often enough that little is lost when the app is closed. `Results.tla`
models this.
-}
hasMoreToSave : { before : Clock } -> Clock -> Bool
hasMoreToSave { before } clock =
    let
        minutes : Clock -> Int
        minutes =
            secondsSinceStart >> (\seconds -> seconds // 60)
    in
    (doneBlock before == Nothing && doneBlock clock /= Nothing)
        || (isTicking before /= isTicking clock)
        || (roundsDone before /= roundsDone clock)
        || (minutes before /= minutes clock)
        || (before.typed /= clock.typed)


score : Clock -> Measure -> Score
score clock measure =
    let
        extraReps : Int
        extraReps =
            clock.typed |> Maybe.map floor |> Maybe.withDefault 0
    in
    case measure of
        ByTime ->
            if stoppedByCap clock then
                StoppedByCap { rounds = roundsDone clock, extraReps = extraReps }

            else
                Time (secondsSinceStart clock)

        ByRounds ->
            RoundsAndReps { rounds = roundsDone clock, extraReps = extraReps }

        ByFinishing ->
            if stoppedByCap clock then
                StoppedByCap { rounds = roundsDone clock, extraReps = extraReps }

            else
                Completed

        ByLoad { withoutLoad } ->
            case clock.typed of
                Just load ->
                    HeaviestLoad load

                Nothing ->
                    score clock withoutLoad

        ByCompletion ->
            Completed


askedInScore : Clock -> Maybe String
askedInScore clock =
    case clock.subject of
        SetByHand _ ->
            Nothing

        Blocks { current } ->
            let
                extraRepsAtCap : Maybe String
                extraRepsAtCap =
                    if stoppedByCap clock then
                        Just "Extra reps"

                    else
                        Nothing
            in
            case Score.measure (Attempt.blockToDo current) of
                ByTime ->
                    extraRepsAtCap

                ByFinishing ->
                    extraRepsAtCap

                ByRounds ->
                    Just "Extra reps"

                ByLoad _ ->
                    Just "Heaviest load, kg"

                ByCompletion ->
                    Nothing


wouldLoseSomething : Clock -> Bool
wouldLoseSomething clock =
    (hasBegunWork clock || not (List.isEmpty (resultsSoFar clock)))
        && (clock.state /= Over || blocksLeft clock > 0 || (askedInScore clock /= Nothing && clock.typed == Nothing))


stoppedByCap : Clock -> Bool
stoppedByCap clock =
    case Format.fixedRoundCount (formatOf clock) of
        Just rounds ->
            roundsDone clock < rounds

        Nothing ->
            False


advance : Int -> Clock -> ( Clock, Maybe Cue )
advance passedMillis clock =
    let
        end : Int
        end =
            Timeline.durationMillis clock.timeline

        elapsed : Int
        elapsed =
            min end (clock.elapsedMillis + passedMillis)
    in
    ( if elapsed == end then
        reach elapsed { clock | state = Over }

      else
        reach elapsed clock
    , Timeline.latestCueBetween clock.elapsedMillis elapsed clock.timeline
    )


{-| The rounds that the clock ends by itself are done once it is past them.
-}
reach : Int -> Clock -> Clock
reach elapsedMillis clock =
    countTimedRounds { clock | elapsedMillis = elapsedMillis }


countTimedRounds : Clock -> Clock
countTimedRounds clock =
    case timedRoundMillis (roundsDone clock + 1) clock of
        Just millis ->
            if workMillisInRound clock >= millis then
                countTimedRounds { clock | splits = clock.splits ++ [ millis // 1000 ] }

            else
                clock

        Nothing ->
            clock


{-| Nothing for a round that only the athlete can end.
-}
timedRoundMillis : Int -> Clock -> Maybe Int
timedRoundMillis number clock =
    case ( clock.subject, formatOf clock ) of
        ( Blocks { current }, OwnPace EndedByClock _ ) ->
            case NonEmpty.getCycling (number - 1) (Attempt.prescriptionToDo current).rounds |> List.map .target of
                [ Seconds seconds ] ->
                    Just (seconds * 1000)

                _ ->
                    Nothing

        _ ->
            Nothing


{-| From this round until the next one that only the athlete can end. They are in the timeline before they begin, because
the phone has to know everything still to come.
-}
planTimedRounds : Int -> Clock -> Clock
planTimedRounds number clock =
    case Maybe.map2 (+) (timedRoundMillis number clock) (Timeline.workStartsInRound number clock.timeline) of
        Just end ->
            if end >= Timeline.durationMillis clock.timeline then
                clock

            else if Format.fixedRoundCount (formatOf clock) == Just number then
                { clock | timeline = Timeline.finish end clock.timeline }

            else
                planTimedRounds (number + 1)
                    { clock | timeline = Timeline.endRound { atMillis = end, restSeconds = Format.restAfter number (formatOf clock) } clock.timeline }

        Nothing ->
            clock


countRound : Clock -> ( Clock, Maybe Cue )
countRound clock =
    if canCountRound clock then
        let
            counted : Clock
            counted =
                { clock | splits = clock.splits ++ [ workMillisInRound clock // 1000 ] }
        in
        if isLastRound clock then
            ( { counted | state = Over, timeline = Timeline.finish clock.elapsedMillis clock.timeline }, Just Finished )

        else
            case Format.restAfter (roundsDone counted) (formatOf clock) of
                0 ->
                    ( startNextRound 0 counted, Nothing )

                restSeconds ->
                    ( startNextRound restSeconds counted, Just RestNow )

    else
        ( clock, Nothing )


{-| To a press, which can come after a later tick.
-}
catchUp : Time.Posix -> Clock -> ( Clock, Maybe Cue )
catchUp at clock =
    if isBeforeLastTick at clock then
        ( clock, Nothing )

    else
        tick at clock


{-| Ticking back to it would give the clock that time twice.
-}
isBeforeLastTick : Time.Posix -> Clock -> Bool
isBeforeLastTick at clock =
    case clock.state of
        Running { lastTick } ->
            Time.posixToMillis at < Time.posixToMillis lastTick

        WaitingForFirstTick ->
            False

        Paused ->
            False

        CannotPlay ->
            False

        Over ->
            False


startNextRound : Int -> Clock -> Clock
startNextRound restSeconds clock =
    { clock | timeline = unplanned clock |> Timeline.endRound { atMillis = clock.elapsedMillis, restSeconds = restSeconds } }
        |> planTimedRounds (roundsDone clock + 1)


{-| A round that ends early moves all that was planned after it.
-}
unplanned : Clock -> Timeline
unplanned clock =
    case formatOf clock of
        OwnPace EndedByClock { capSeconds } ->
            Timeline.forgetAfter { atMillis = clock.elapsedMillis, endMillis = Timeline.workStartsAt clock.timeline + capSeconds * 1000 } clock.timeline

        ForTime _ ->
            clock.timeline

        Amrap _ ->
            clock.timeline

        AmrapWithRest _ ->
            clock.timeline

        OwnPace EndedByAthlete _ ->
            clock.timeline

        Emom _ ->
            clock.timeline

        Intervals _ ->
            clock.timeline

        FollowAlong _ ->
            clock.timeline


{-| Also during a rest that interrupts a round, for who finished it just before.
-}
canCountRound : Clock -> Bool
canCountRound clock =
    isTicking clock
        && Format.athleteEndsRounds (formatOf clock)
        && (hasBegunRound clock || Maybe.map .phase (currentSegment clock) == Just Work)


hasBegunRound : Clock -> Bool
hasBegunRound clock =
    workMillisInRound clock > 0


workMillisInRound : Clock -> Int
workMillisInRound clock =
    Timeline.workMillisIn { round = roundsDone clock + 1, untilMillis = clock.elapsedMillis } clock.timeline


currentSegment : Clock -> Maybe Segment
currentSegment clock =
    Timeline.segmentAt clock.elapsedMillis clock.timeline


roundToEnd : Clock -> Maybe RoundToEnd
roundToEnd clock =
    if canCountRound clock then
        Just
            { number = roundsDone clock + 1
            , label =
                if isLastRound clock then
                    "Finish"

                else
                    "Round done"
            }

    else
        Nothing


isLastRound : Clock -> Bool
isLastRound clock =
    Format.fixedRoundCount (formatOf clock) == Just (roundsDone clock + 1)


roundsDone : Clock -> Int
roundsDone clock =
    if Format.athleteEndsRounds (formatOf clock) then
        List.length clock.splits

    else
        case currentSegment clock of
            Just segment ->
                if segment.phase == Rest then
                    segment.round

                else
                    segment.round - 1

            Nothing ->
                Format.fixedRoundCount (formatOf clock) |> Maybe.withDefault 0


{-| None for a video, which only plays inside Coach.
-}
notification : Maybe Notification -> Clock -> Maybe Notification
notification before clock =
    if Format.isFollowAlong (formatOf clock) then
        Nothing

    else
        clockNotification before clock


{-| Until the first tick nobody knows when the timeline began, so it stays what it was.
-}
clockNotification : Maybe Notification -> Clock -> Maybe Notification
clockNotification before clock =
    case clock.state of
        WaitingForFirstTick ->
            before

        Running { lastTick } ->
            let
                moment : Int -> Time.Posix
                moment millis =
                    Time.millisToPosix (Time.posixToMillis lastTick - clock.elapsedMillis + millis)
            in
            Just
                (Notification.Ticking
                    { readings = Timeline.segments clock.timeline |> List.map (\segment -> reading moment segment (atStartOf segment clock))
                    , cues = Timeline.cues clock.timeline |> List.map (Tuple.mapFirst moment)
                    , endsAt = moment (Timeline.durationMillis clock.timeline)
                    }
                )

        Paused ->
            currentSegment clock
                |> Maybe.map (\segment -> Notification.Paused (reading Time.millisToPosix segment clock))

        CannotPlay ->
            Nothing

        Over ->
            Nothing


{-| With the rounds that were done by then, or will be.
-}
atStartOf : Segment -> Clock -> Clock
atStartOf { phase, round, startMillis } clock =
    let
        done : Int
        done =
            if phase == Rest then
                round

            else
                round - 1
    in
    reach startMillis { clock | splits = List.take done clock.splits }


reading : (Int -> Time.Posix) -> Segment -> Clock -> Reading
reading moment segment clock =
    let
        { zero, countsDown } =
            count segment clock
    in
    { from = moment clock.elapsedMillis
    , phase = segment.phase
    , title = phaseName segment.phase :: roundText segment clock |> String.join " · "
    , detail = setsText segment clock |> String.join " · "
    , zero = moment zero
    , countsDown = countsDown
    , roundToEnd = roundToEnd clock
    }


{-| None on a clock without a workout.
-}
setsText : Segment -> Clock -> List String
setsText segment clock =
    case currentOrNextRound clock of
        [] ->
            []

        rows ->
            [ if segment.phase == Rest && not (interruptsRound segment clock) then
                "Next: " ++ Prescription.describeRound rows

              else
                Prescription.describeRound rows
            ]


{-| A rest after which you go on where you stopped.
-}
interruptsRound : Segment -> Clock -> Bool
interruptsRound segment clock =
    segment.phase == Rest && hasBegunRound clock


currentOrNextRound : Clock -> List Prescription.Row
currentOrNextRound =
    twoRoundsToDo >> List.head >> Maybe.withDefault []


twoRoundsToDo : Clock -> List (List Prescription.Row)
twoRoundsToDo clock =
    case clock.subject of
        SetByHand _ ->
            []

        Blocks { current } ->
            List.range (roundsDone clock + 1) (Format.fixedRoundCount (formatOf clock) |> Maybe.withDefault (roundsDone clock + 2))
                |> List.take 2
                |> List.map (\number -> Prescription.roundRows number (Attempt.prescriptionToDo current))


phaseName : Phase -> String
phaseName phase =
    case phase of
        GetReady ->
            "Get ready"

        Work ->
            "Work"

        Rest ->
            "Rest"


blocksLeft : Clock -> Int
blocksLeft clock =
    case clock.subject of
        SetByHand _ ->
            0

        Blocks { later } ->
            List.length later


nameOf : Clock -> String
nameOf clock =
    case clock.subject of
        SetByHand _ ->
            "Timer"

        Blocks { workout } ->
            workout.name


roundText : Segment -> Clock -> List String
roundText segment clock =
    let
        round : String
        round =
            "Round " ++ String.fromInt (roundsDone clock + 1)
    in
    case ( Format.fixedRoundCount (formatOf clock), segment.phase ) of
        ( Just 1, _ ) ->
            []

        ( Just rounds, Rest ) ->
            if roundsDone clock == rounds then
                []

            else
                [ round ++ " of " ++ String.fromInt rounds ++ " is next" ]

        ( Just rounds, _ ) ->
            [ round ++ " of " ++ String.fromInt rounds ]

        ( Nothing, Rest ) ->
            [ if interruptsRound segment clock then
                round ++ ": go on where you stopped"

              else
                round ++ " is next"
            ]

        ( Nothing, _ ) ->
            [ round ]


capText : Clock -> List String
capText clock =
    case formatOf clock of
        ForTime { capSeconds } ->
            [ "Cap " ++ Format.clockTime capSeconds ]

        OwnPace _ { capSeconds } ->
            [ "Total " ++ Format.clockTime (secondsSinceStart clock) ++ " · Cap " ++ Format.clockTime capSeconds ]

        Amrap _ ->
            []

        AmrapWithRest _ ->
            []

        Emom _ ->
            []

        Intervals _ ->
            []

        FollowAlong _ ->
            []


secondsShown : Segment -> Clock -> Int
secondsShown segment clock =
    let
        { zero, countsDown } =
            count segment clock
    in
    if countsDown then
        (zero - clock.elapsedMillis + 999) // 1000

    else
        (clock.elapsedMillis - zero) // 1000


count : Segment -> Clock -> { zero : Int, countsDown : Bool }
count segment clock =
    case ( formatOf clock, segment.phase ) of
        ( ForTime _, Work ) ->
            { zero = Timeline.workStartsAt clock.timeline, countsDown = False }

        ( OwnPace _ _, Work ) ->
            case timedRoundMillis (roundsDone clock + 1) clock of
                Just millis ->
                    { zero = segment.startMillis + millis, countsDown = True }

                Nothing ->
                    { zero = segment.startMillis, countsDown = False }

        _ ->
            { zero = segment.endMillis, countsDown = True }


secondsSinceStart : Clock -> Int
secondsSinceStart clock =
    millisSinceStart clock // 1000


millisSinceStart : Clock -> Int
millisSinceStart clock =
    max 0 (clock.elapsedMillis - Timeline.workStartsAt clock.timeline)


overTitle : Clock -> String
overTitle clock =
    if stoppedByCap clock then
        "Time cap"

    else
        "Well done!"


roundsOutOfTotal : Clock -> List String
roundsOutOfTotal clock =
    case ( Format.fixedRoundCount (formatOf clock), roundsDone clock ) of
        ( Just 1, _ ) ->
            []

        ( Just rounds, done ) ->
            [ String.fromInt done ++ " of " ++ String.fromInt rounds ++ " rounds" ]

        ( Nothing, 1 ) ->
            [ "1 round done" ]

        ( Nothing, done ) ->
            [ String.fromInt done ++ " rounds done" ]
