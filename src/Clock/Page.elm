module Clock.Page exposing (Effect(..), Model, Msg(..), State, init, isTicking, update, view)

import Clock.Timeline as Timeline exposing (Cue(..), Phase(..), Segment, Timeline)
import Html exposing (Html)
import Html.Attributes as Attr
import Time
import Timer.Format as Format exposing (Format(..))
import UI.Button as Button
import UI.RowList as RowList
import Workouts.Part as Part exposing (Movement, Part)


type alias Model =
    { format : Format
    , movements : List Movement
    , timeline : Timeline
    , elapsedMillis : Int
    , state : State
    , roundsDone : Int
    , laterParts : List Part
    }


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
    | NextPartPressed
    | LeavePressed


type Effect
    = NoEffect
    | PlayCue Cue
    | Leave


init : Format -> List Movement -> List Part -> Model
init format movements laterParts =
    { format = format
    , movements = movements
    , timeline = Timeline.fromFormat format
    , elapsedMillis = 0
    , state = WaitingForFirstTick
    , roundsDone = 0
    , laterParts = laterParts
    }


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

        ( NextPartPressed, _ ) ->
            ( nextPart model |> Maybe.map .start |> Maybe.withDefault model, NoEffect )

        ( LeavePressed, _ ) ->
            ( model, Leave )

        _ ->
            ( model, NoEffect )


{-| Not while the clock runs, so that a stray tap cannot end a part.
-}
nextPart : Model -> Maybe { name : String, start : Model }
nextPart model =
    case ( isTicking model, model.laterParts ) of
        ( False, next :: later ) ->
            Just { name = Part.kindName next.kind, start = init next.format next.movements later }

        _ ->
            Nothing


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
    if not (canCountRound model) then
        ( model, NoEffect )

    else if roundsLeftIncludingCurrent model == Just 1 then
        ( { model | roundsDone = model.roundsDone + 1, state = Over }, PlayCue Finished )

    else
        ( { model | roundsDone = model.roundsDone + 1 }, NoEffect )


canCountRound : Model -> Bool
canCountRound model =
    isTicking model
        && (currentSegment model |> Maybe.map .phase |> (==) (Just Work))
        && athleteDecidesWhenRoundIsDone model.format


athleteDecidesWhenRoundIsDone : Format -> Bool
athleteDecidesWhenRoundIsDone format =
    case format of
        ForTime _ ->
            True

        Amrap _ ->
            True

        Emom _ ->
            False

        Intervals _ ->
            False


currentSegment : Model -> Maybe Segment
currentSegment model =
    Timeline.segmentAt model.elapsedMillis model.timeline


roundsLeftIncludingCurrent : Model -> Maybe Int
roundsLeftIncludingCurrent model =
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
    case currentSegment model of
        Just segment ->
            if segment.phase == Rest then
                segment.round

            else
                segment.round - 1

        Nothing ->
            0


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
        [ RowList.amounts (Part.doses model.movements)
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
                viewNextPart Button.secondary model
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
        [ Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            (if List.isEmpty model.laterParts then
                [ Button.primary { label = "Done", onPress = LeavePressed } ]

             else
                [ viewNextPart Button.primary model
                , Button.secondary { label = "Stop", onPress = LeavePressed }
                ]
            )
        ]


viewNextPart : ({ label : String, onPress : Msg } -> Html Msg) -> Model -> Html Msg
viewNextPart button model =
    case nextPart model of
        Just { name } ->
            button { label = "Next: " ++ name, onPress = NextPartPressed }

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
    if model.roundsDone == 1 then
        "1 round done"

    else
        String.fromInt model.roundsDone ++ " rounds done"


secondsShown : Segment -> Model -> Int
secondsShown segment model =
    case ( model.format, segment.phase ) of
        ( ForTime _, Work ) ->
            workedSeconds model

        _ ->
            (segment.endMillis - model.elapsedMillis + 999) // 1000


workedSeconds : Model -> Int
workedSeconds model =
    (model.elapsedMillis - Timeline.durationMillis model.timeline) // 1000 + Format.totalSeconds model.format


overTitle : Model -> String
overTitle model =
    case model.format of
        ForTime { rounds } ->
            if model.roundsDone == rounds then
                "Well done!"

            else
                "Time cap"

        _ ->
            "Well done!"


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
