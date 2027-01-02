module Clock.Page exposing (Effect(..), Model, Msg(..), colours, update, view, viewBar, viewQuestion)

import Clock.Clock as Clock exposing (Clock, State(..), Subject(..), VideoBeside(..), VideoMoment, VideoState(..))
import Clock.Timeline as Timeline exposing (Cue, Phase(..), Segment)
import Exercises.Json
import Exercises.Video as Video exposing (Video)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Html.Keyed as Keyed
import Json.Decode as Decode exposing (Decoder)
import Route exposing (Route)
import Time
import Timer.Format as Format exposing (Format(..))
import UI.Button as Button
import UI.Icon as Icon
import UI.NumberField as NumberField
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Sheet as Sheet
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.WordFor as WordFor
import Workouts.BlockResult as BlockResult exposing (BlockResult)
import Workouts.ChangesView as ChangesView
import Workouts.Prescription as Prescription
import Workouts.Set as Set


type alias Model =
    Clock


type Msg
    = Ticked Time.Posix
    | PausePressed
    | ResumePressed
    | RoundDone
    | NumberTyped String
    | NextBlockPressed
    | PausePressedOnPhone Time.Posix
    | ResumePressedOnPhone Time.Posix
    | RoundDonePressedOnPhone { at : Time.Posix, round : Int }
    | BackPressed
    | StopPressed
    | VideoMoved VideoMoment
    | VideoFailed


type Effect
    = NoEffect
    | PlayCue Cue
    | ReachCue Cue
    | GoBack
    | Stop


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        Ticked now ->
            Clock.tick now model |> andReach

        PausePressed ->
            ( Clock.pause model, NoEffect )

        ResumePressed ->
            ( Clock.resume model, NoEffect )

        RoundDone ->
            Clock.countRound model |> Tuple.mapSecond (Maybe.map PlayCue >> Maybe.withDefault NoEffect)

        NumberTyped text ->
            ( Clock.fillIn (String.toFloat text) model, NoEffect )

        NextBlockPressed ->
            ( Clock.nextBlock model |> Maybe.map .start |> Maybe.withDefault model, NoEffect )

        PausePressedOnPhone at ->
            Clock.tick at model |> Tuple.mapFirst Clock.pause |> andReach

        ResumePressedOnPhone at ->
            ( Clock.resumeAt at model, NoEffect )

        RoundDonePressedOnPhone press ->
            endRoundOnPhone press model

        BackPressed ->
            ( model, GoBack )

        StopPressed ->
            ( model, Stop )

        VideoMoved moment ->
            ( Clock.followVideo moment model, NoEffect )

        VideoFailed ->
            ( Clock.stopWithoutVideo model, NoEffect )


{-| Only the round that the press was made for, so that a late press does not end the next one.
-}
endRoundOnPhone : { at : Time.Posix, round : Int } -> Model -> ( Model, Effect )
endRoundOnPhone { at, round } model =
    let
        ( caughtUp, reached ) =
            Clock.catchUp at model
    in
    if (Clock.roundToEnd caughtUp |> Maybe.map .number) == Just round then
        case Clock.countRound caughtUp of
            ( counted, Just cue ) ->
                ( counted, PlayCue cue )

            ( counted, Nothing ) ->
                andReach ( counted, reached )

    else
        andReach ( caughtUp, reached )


andReach : ( Model, Maybe Cue ) -> ( Model, Effect )
andReach =
    Tuple.mapSecond (Maybe.map ReachCue >> Maybe.withDefault NoEffect)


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
    case ( Clock.currentSegment model, Clock.formatOf model ) of
        ( Nothing, _ ) ->
            bar { title = Clock.overTitle model, sets = [], seconds = Clock.secondsSinceStart model } []

        ( Just _, FollowAlong _ ) ->
            bar { title = Format.name (Clock.formatOf model), sets = [], seconds = Clock.secondsSinceStart model } []

        ( Just segment, _ ) ->
            bar
                { title = Clock.phaseName segment.phase, sets = Clock.setsText segment model, seconds = Clock.secondsShown segment model }
                [ viewPauseOrResumeIcon Button.icon model ]


viewPauseOrResumeIcon : ({ label : String, icon : Html Msg, onPress : Msg } -> Html Msg) -> Model -> Html Msg
viewPauseOrResumeIcon button model =
    if Clock.needsTicks model then
        button { label = "Pause", icon = Icon.pause, onPress = PausePressed }

    else
        button { label = "Resume", icon = Icon.play, onPress = ResumePressed }


viewQuestion : Sheet.Place -> { onGoBack : msg, onStartNew : msg, onClose : msg } -> Model -> Html msg
viewQuestion place { onGoBack, onStartNew, onClose } model =
    Sheet.view place
        { title =
            case model.subject of
                SetByHand _ ->
                    "Leave the timer?"

                Blocks { workout } ->
                    "Leave " ++ workout.name ++ "?"
        , corner = Html.text ""
        , action = Html.text ""
        , onClose = onClose
        }
        [ Html.p [] [ Html.text "There is only one clock. Once you start another, you cannot go back to this one." ]
        , Html.div [ Attr.class "flex flex-col gap-3" ]
            [ Button.secondary { label = "Go back to it", onPress = onGoBack }
            , Button.secondary { label = "Start the new one", onPress = onStartNew }
            ]
        ]


{-| Only a clock that is over links to the wiki: a stray tap must not take you away from a running one.
-}
view : Links Route -> Model -> Html Msg
view links model =
    case ( Clock.currentSegment model, Clock.formatOf model, model.videoBeside ) of
        ( Just _, FollowAlong { video }, _ ) ->
            viewVideo video model

        ( Just segment, _, VideoAt beside ) ->
            viewBesideVideo beside
                model
                { title = Clock.phaseName segment.phase
                , details =
                    if model.state == WaitingForVideo then
                        [ "The clock starts when the video plays." ]

                    else
                        Clock.setsText segment model ++ Clock.roundText segment model
                , seconds = Clock.secondsShown segment model
                , progress = viewProgress model
                }
                ((if model.state == WaitingForVideo then
                    [ Button.secondary { label = "Start without it", onPress = ResumePressed } ]

                  else
                    [ viewRoundDoneOrNextBlock model, viewPauseOrResumeIcon Button.secondaryIcon model ]
                 )
                    ++ [ Button.secondaryIcon { label = "Stop", icon = Icon.stop, onPress = StopPressed } ]
                )

        ( Just segment, _, _ ) ->
            viewSegment segment model

        ( Nothing, _, VideoAt beside ) ->
            if Clock.blocksLeft model == 0 then
                viewOver links model

            else
                viewBesideVideo beside
                    model
                    { title = Clock.overTitle model, details = Clock.roundsOutOfTotal model, seconds = Clock.secondsSinceStart model, progress = Html.text "" }
                    [ viewMissingPartOfScore model, viewNextBlock Button.primary model, Button.secondary { label = "End workout", onPress = StopPressed } ]

        ( Nothing, _, _ ) ->
            viewOver links model


{-| All around the video, because YouTube allows nothing on top of its player.
-}
viewBesideVideo : { video : Video, seconds : Int } -> Model -> { title : String, details : List String, seconds : Int, progress : Html Msg } -> List (Html Msg) -> Html Msg
viewBesideVideo beside model { title, details, seconds, progress } controls =
    Html.div [ Attr.class "flex min-h-0 flex-1 flex-col" ]
        [ Html.div [ Attr.class "flex shrink-0 flex-col gap-2 p-2 lying:flex-row lying:items-center" ]
            [ Html.div [ Attr.class "flex min-w-0 flex-1 items-center gap-2" ]
                [ Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed }
                , Html.div [ Attr.class "min-w-0 flex-1", Attr.attribute "role" "status" ]
                    (Html.h1 [ Attr.class "text-title" ] [ Html.text title ]
                        :: List.map (\text -> Html.p [ Attr.class "text-lead" ] [ Html.text text ]) details
                    )
                , Html.p [ Attr.class "text-clock-phase tabular-nums", Attr.attribute "role" "timer" ] [ Html.text (Format.clockTime seconds) ]
                ]
            , Html.div [ Attr.class "flex items-center gap-2" ] controls
            ]
        , progress
        , viewPlayer { video = beside.video, seconds = beside.seconds, playsAtOnce = model.state == WaitingForVideo } model
        ]


{-| YouTube allows nothing on top of its player. The key gives the next block a player of its own.
-}
viewVideo : Video -> Model -> Html Msg
viewVideo video model =
    Html.div [ Attr.class "flex min-h-0 flex-1 flex-col" ]
        [ Html.div [ Attr.class "flex min-h-12 shrink-0 items-center gap-1 px-1" ]
            [ Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed }
            , Html.h1 [ Attr.class "min-w-0 flex-1 truncate text-title" ] [ Html.text (Clock.nameOf model) ]
            , viewNextBlock Button.quiet model
            , Button.quiet { label = "Stop", onPress = StopPressed }
            ]
        , viewVideoProblem (model.state == CannotPlay)
        , Keyed.node "div"
            [ Attr.class "flex min-h-0 flex-1" ]
            [ ( String.fromInt (Clock.blocksLeft model)
              , viewPlayer { video = video, seconds = Clock.secondsSinceStart model, playsAtOnce = True } model
              )
            ]
        ]


viewVideoProblem : Bool -> Html msg
viewVideoProblem cannotPlay =
    Optional.when cannotPlay
        (Html.p [ Attr.class "px-4 py-2", Attr.attribute "role" "alert" ] [ Html.text "This video cannot play now. It needs a network, or it is no longer on YouTube." ])


viewPlayer : { video : Video, seconds : Int, playsAtOnce : Bool } -> Model -> Html Msg
viewPlayer { video, seconds, playsAtOnce } model =
    Html.node "follow-along"
        [ Attr.class "flex min-h-0 flex-1"
        , Attr.title ("Video of " ++ Clock.nameOf model)
        , Attr.attribute "address" (Video.playerAddress video)
        , Attr.attribute "starts-at" (String.fromInt seconds)
        , Attr.attribute "autoplay"
            (if playsAtOnce then
                "1"

             else
                "0"
            )
        , Events.on "videomoved" (Decode.map VideoMoved (Decode.field "detail" momentDecoder))
        , Events.on "videofailed" (Decode.succeed VideoFailed)
        ]
        []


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
        { title = Clock.phaseName segment.phase
        , detail = Clock.roundText segment model
        , seconds = Clock.secondsShown segment model
        , cap = Clock.capText model
        , progress = viewProgress model
        }
        [ viewVideoProblem (model.videoBeside == CannotPlayBeside)
        , viewCurrentOrNextRound segment model
        , Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            [ viewRoundDoneOrNextBlock model
            , Html.div [ Attr.class "grid grid-cols-2 gap-3" ]
                [ viewPauseOrResume model
                , Button.secondary { label = "Stop", onPress = StopPressed }
                ]
            ]
        ]


viewRoundDoneOrNextBlock : Model -> Html Msg
viewRoundDoneOrNextBlock model =
    case Clock.roundToEnd model of
        Just { label } ->
            Button.secondary { label = label, onPress = RoundDone }

        Nothing ->
            viewNextBlock Button.secondary model


viewPauseOrResume : Model -> Html Msg
viewPauseOrResume model =
    if model.state == Paused then
        Button.secondary { label = "Resume", onPress = ResumePressed }

    else
        Button.secondary { label = "Pause", onPress = PausePressed }


viewCurrentOrNextRound : Segment -> Model -> Html msg
viewCurrentOrNextRound segment model =
    case Clock.currentOrNextRound model of
        [] ->
            Html.text ""

        rows ->
            Html.div [ Attr.class "flex flex-col gap-1" ]
                [ Optional.when (segment.phase == Rest && not (Clock.interruptsRound segment model))
                    (Html.p [ Attr.class "text-lead" ] [ Html.text "Next" ])
                , rows
                    |> List.map (\row -> { label = Html.text (Prescription.amountWithLoad row), content = [ Html.text (Set.name row) ] })
                    |> RowList.labelled
                        (if List.length rows < 5 then
                            Attr.class "text-clock-sets"

                         else
                            Attr.class "text-clock-many-sets"
                        )
                , case ( segment.phase == Rest, rows, List.filter ((/=) rows) (Clock.twoRoundsToDo model) ) of
                    ( False, [ _ ], [ different ] ) ->
                        Html.p [ Attr.class "text-lead" ] [ Html.text ("Next: " ++ Prescription.describeRound different) ]

                    _ ->
                        Html.text ""
                ]


viewOver : Links Route -> Model -> Html Msg
viewOver links model =
    screen model
        { title = Clock.overTitle model
        , detail = Clock.roundsOutOfTotal model
        , seconds = Clock.secondsSinceStart model
        , cap = []
        , progress = Html.text ""
        }
        [ viewMissingPartOfScore model
        , viewSplits links model.splits
        , viewResults links (Clock.resultsSoFar model)
        , Html.div [ Attr.class "flex w-full flex-col gap-3" ]
            (case Clock.nextBlock model of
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
    Clock.askedInScore model
        |> Optional.view
            (\label -> NumberField.view { label = label, startsAs = model.typed |> Maybe.map String.fromFloat |> Maybe.withDefault "", onInput = NumberTyped })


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
                    , content = LinkedText.view links (BlockResult.describe result) ++ [ ChangesView.view links result.attempt ]
                    }
                )
            |> RowList.labelled (Attr.class "text-lead")


viewNextBlock : ({ label : String, onPress : Msg } -> Html Msg) -> Model -> Html Msg
viewNextBlock button model =
    case Clock.nextBlock model of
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
            , Html.p [ Attr.class "truncate text-title" ] [ Html.text (Clock.nameOf model) ]
            ]
        , progress
        , Html.div [ Attr.class "flex flex-1 flex-col items-center justify-between gap-6 px-4 pt-4 pb-8 lying:flex-row lying:justify-evenly lying:py-2" ]
            [ Html.div [ Attr.class "flex grow flex-col items-center justify-evenly gap-4 lying:sticky lying:top-2 lying:bottom-2 lying:grow-0" ]
                [ Html.div [ Attr.class "flex flex-col items-center gap-1", Attr.attribute "role" "status" ]
                    (Html.h1 [ Attr.class "text-clock-phase" ] [ Html.text title ] :: viewLines detail)
                , Html.div [ Attr.class "flex flex-col items-center gap-2" ]
                    (Html.p [ Attr.class "text-clock tabular-nums lying:text-clock-lying", Attr.attribute "role" "timer" ] [ Html.text (Format.clockTime seconds) ]
                        :: viewLines cap
                    )
                ]
            , Html.div [ Attr.class "flex w-full max-w-page flex-col items-center gap-6 lying:max-w-clock-controls" ]
                controls
            ]
        ]


viewProgress : Model -> Html msg
viewProgress model =
    let
        partDone : Float
        partDone =
            toFloat (Clock.millisSinceStart model) / toFloat (Timeline.durationMillis model.timeline - Timeline.workStartsAt model.timeline)
    in
    Html.div [ Attr.class "flex h-1.5 shrink-0 material-progress" ]
        [ Html.div [ Attr.class "material-progress-done", Attr.style "flex-grow" (String.fromFloat partDone) ] [] ]


{-| Main paints all of the window with them, also behind the rail of a tablet.
-}
colours : Model -> Html.Attribute msg
colours model =
    Attr.class
        (case ( Clock.currentSegment model |> Maybe.map .phase, Format.isFollowAlong (Clock.formatOf model) ) of
            ( Just Work, False ) ->
                "bg-work text-on-work"

            ( Just Rest, False ) ->
                "bg-rest text-on-rest"

            _ ->
                "bg-surface text-ink"
        )
