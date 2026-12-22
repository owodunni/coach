module Clock.Page exposing (Effect(..), Model, Msg(..), State, init, isTicking, update, view)

import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Segment, Timeline)
import Html exposing (Html)
import Html.Attributes as Attr
import Time
import Timer.Format as Format exposing (Format(..))
import UI.Button as Button
import UI.RowList as RowList
import Workouts.Workout exposing (Movement)


type alias Model =
    { format : Format
    , movements : List Movement
    , timeline : Timeline
    , elapsed : Int
    , state : State
    , roundsDone : Int
    }


{-| Running remembers the last tick, to add the time that really passed even
when ticks come late.
-}
type State
    = Running (Maybe Time.Posix)
    | Paused
    | Over


type Msg
    = Ticked Time.Posix
    | PausePressed
    | ResumePressed
    | RoundDone
    | LeavePressed


type Effect
    = NoEffect
    | PlayCue Cue
    | Leave


init : Format -> List Movement -> Model
init format movements =
    { format = format
    , movements = movements
    , timeline = Timeline.fromFormat format
    , elapsed = 0
    , state = Running Nothing
    , roundsDone = 0
    }


isTicking : Model -> Bool
isTicking model =
    case model.state of
        Running _ ->
            True

        Paused ->
            False

        Over ->
            False


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        Ticked now ->
            case model.state of
                Running lastTick ->
                    tick now lastTick model

                Paused ->
                    ( model, NoEffect )

                Over ->
                    ( model, NoEffect )

        PausePressed ->
            ( if isTicking model then
                { model | state = Paused }

              else
                model
            , NoEffect
            )

        ResumePressed ->
            ( if model.state == Paused then
                { model | state = Running Nothing }

              else
                model
            , NoEffect
            )

        RoundDone ->
            countRound model

        LeavePressed ->
            ( model, Leave )


tick : Time.Posix -> Maybe Time.Posix -> Model -> ( Model, Effect )
tick now lastTick model =
    let
        passed : Int
        passed =
            lastTick
                |> Maybe.map (\last -> max 0 (Time.posixToMillis now - Time.posixToMillis last))
                |> Maybe.withDefault 0

        elapsed : Int
        elapsed =
            min (Timeline.end model.timeline) (model.elapsed + passed)
    in
    ( { model
        | elapsed = elapsed
        , state =
            if elapsed == Timeline.end model.timeline then
                Over

            else
                Running (Just now)
      }
    , Timeline.cueBetween model.elapsed elapsed model.timeline
        |> Maybe.map PlayCue
        |> Maybe.withDefault NoEffect
    )


countRound : Model -> ( Model, Effect )
countRound model =
    if not (canCountRound model) then
        ( model, NoEffect )

    else if roundsLeft model == Just 1 then
        ( { model | roundsDone = model.roundsDone + 1, state = Over }, PlayCue Finished )

    else
        ( { model | roundsDone = model.roundsDone + 1 }, NoEffect )


{-| Only the athlete knows when a round is done, unless the clock sets the pace.
-}
canCountRound : Model -> Bool
canCountRound model =
    isTicking model
        && (Timeline.at model.elapsed model.timeline |> Maybe.map .phase |> (==) (Just Work))
        && (case model.format of
                ForTime _ ->
                    True

                Amrap _ ->
                    True

                Emom _ ->
                    False

                Intervals _ ->
                    False
           )


{-| Including the one being done. Nothing when there is no fixed number.
-}
roundsLeft : Model -> Maybe Int
roundsLeft model =
    case model.format of
        ForTime { rounds } ->
            Just (rounds - model.roundsDone)

        Amrap _ ->
            Nothing

        Emom { rounds } ->
            Just (rounds - pacedRoundsDone model)

        Intervals { rounds } ->
            Just (rounds - pacedRoundsDone model)


pacedRoundsDone : Model -> Int
pacedRoundsDone model =
    case Timeline.at model.elapsed model.timeline of
        Just segment ->
            if segment.phase == Rest then
                segment.round

            else
                segment.round - 1

        Nothing ->
            0


view : Model -> Html Msg
view model =
    case ( model.state, Timeline.at model.elapsed model.timeline ) of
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
        [ RowList.pairs (List.map (\movement -> ( movement.dose, movement.exercise.name )) model.movements)
        , Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            [ if canCountRound model then
                Button.secondary
                    { label =
                        if roundsLeft model == Just 1 then
                            "Finish"

                        else
                            "Round done"
                    , onPress = RoundDone
                    }

              else
                Html.text ""
            , Html.div [ Attr.class "grid grid-cols-2 gap-3" ]
                [ if model.state == Paused then
                    Button.secondary { label = "Resume", onPress = ResumePressed }

                  else
                    Button.secondary { label = "Pause", onPress = PausePressed }
                , Button.secondary { label = "Stop", onPress = LeavePressed }
                ]
            ]
        ]


viewOver : Model -> Html Msg
viewOver model =
    screen
        { colours = "bg-surface text-ink"
        , title = overTitle model
        , detail = resultText model
        , seconds = workedSeconds model
        }
        [ Button.primary { label = "Done", onPress = LeavePressed } ]


{-| The time above the controls, or beside them when the phone lies on its side.
-}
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
    case roundsLeft model of
        Just 1 ->
            "Last round"

        Just left ->
            String.fromInt left ++ " rounds left"

        Nothing ->
            roundsDoneText model


roundsDoneText : Model -> String
roundsDoneText model =
    if model.roundsDone == 1 then
        "1 round done"

    else
        String.fromInt model.roundsDone ++ " rounds done"


{-| Down to the end of the segment, except for time, where the clock counts up
to your result.
-}
secondsShown : Segment -> Model -> Int
secondsShown segment model =
    case ( model.format, segment.phase ) of
        ( ForTime _, Work ) ->
            workedSeconds model

        _ ->
            (segment.endsAt - model.elapsed + 999) // 1000


workedSeconds : Model -> Int
workedSeconds model =
    (model.elapsed - Timeline.end model.timeline) // 1000 + Format.totalSeconds model.format


overTitle : Model -> String
overTitle model =
    if roundsLeft model == Just 0 || not (isForTime model.format) then
        "Well done!"

    else
        "Time cap"


resultText : Model -> String
resultText model =
    case model.format of
        ForTime { rounds } ->
            String.fromInt model.roundsDone ++ " of " ++ String.fromInt rounds ++ " rounds"

        Amrap _ ->
            roundsDoneText model

        Emom { rounds } ->
            String.fromInt rounds ++ " rounds"

        Intervals { rounds } ->
            String.fromInt rounds ++ " rounds"


isForTime : Format -> Bool
isForTime format =
    case format of
        ForTime _ ->
            True

        _ ->
            False
