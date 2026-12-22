module Main exposing (main)

import Backend
import Backend.LibraryJson as LibraryJson
import Browser
import Browser.Navigation as Nav
import Clock.Page as Clock
import Clock.Timeline exposing (Cue(..))
import Exercises.Page as Exercises
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Keyed as Keyed
import Import.Page as Import
import Json.Decode as Decode
import Route exposing (Route)
import Task
import Time
import Timer.Format exposing (Format)
import Timer.Page as Timer
import Today.Day as Day exposing (Day)
import Today.Page as Today
import UI.Button as Button
import UI.Screen as Screen
import Url exposing (Url)
import Workouts.Library as Library exposing (Library)
import Workouts.Page as Workouts
import Workouts.Workout exposing (Movement, Workout)


type alias Model =
    { key : Nav.Key
    , route : Route
    , day : Maybe Day
    , library : LibraryState
    , today : Today.Model
    , timer : Timer.Model
    , import_ : Import.Model
    , clock : Maybe Clock.Model
    }


type LibraryState
    = Loading
    | Loaded Library
    | Unavailable


type Msg
    = LinkClicked Browser.UrlRequest
    | UrlChanged Url
    | DayMayHaveChanged
    | DayRead Day
    | LibraryAnswered Decode.Value
    | LibraryRequested
    | WorkoutStarted Workout
    | TodayMsg Today.Msg
    | TimerMsg Timer.Msg
    | ImportMsg Import.Msg
    | ClockMsg Clock.Msg


main : Program () Model Msg
main =
    Browser.application
        { init = \() -> init
        , update = update
        , view = view
        , subscriptions = subscriptions
        , onUrlRequest = LinkClicked
        , onUrlChange = UrlChanged
        }


init : Url -> Nav.Key -> ( Model, Cmd Msg )
init url key =
    let
        ( model, showRoute ) =
            show (Route.fromUrl url)
                { key = key
                , route = Route.Today
                , day = Nothing
                , library = Loading
                , today = Today.init
                , timer = Timer.init
                , import_ = Import.init
                , clock = Nothing
                }
    in
    ( model, Cmd.batch [ showRoute, readDay, Backend.requestLibrary () ] )


readDay : Cmd Msg
readDay =
    Task.map2 Day.fromTime Time.here Time.now
        |> Task.perform DayRead


subscriptions : Model -> Sub Msg
subscriptions model =
    Sub.batch
        [ Backend.libraryAnswered LibraryAnswered

        -- Android keeps the app alive overnight, and tomorrow has its own workout.
        , Time.every (60 * 1000) (\_ -> DayMayHaveChanged)
        , if model.clock |> Maybe.map Clock.isTicking |> Maybe.withDefault False then
            Time.every 100 (Clock.Ticked >> ClockMsg)

          else
            Sub.none
        ]


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        LinkClicked (Browser.Internal url) ->
            ( model, Nav.pushUrl model.key (Url.toString url) )

        LinkClicked (Browser.External href) ->
            ( model, Nav.load href )

        UrlChanged url ->
            show (Route.fromUrl url) model

        DayMayHaveChanged ->
            ( model, readDay )

        DayRead day ->
            ( { model | day = Just day }, Cmd.none )

        LibraryAnswered answer ->
            ( { model
                | library =
                    answer
                        |> Decode.decodeValue LibraryJson.decoder
                        |> Result.map Loaded
                        |> Result.withDefault Unavailable
              }
            , Cmd.none
            )

        LibraryRequested ->
            ( { model | library = Loading }, Backend.requestLibrary () )

        WorkoutStarted workout ->
            startClock workout.format workout.movements model

        TodayMsg todayMsg ->
            ( { model | today = Today.update todayMsg model.today }, Cmd.none )

        TimerMsg timerMsg ->
            let
                ( timer, effect ) =
                    Timer.update timerMsg model.timer
            in
            performTimer effect { model | timer = timer }

        ImportMsg importMsg ->
            let
                ( import_, effect ) =
                    Import.update importMsg model.import_
            in
            performImport effect { model | import_ = import_ }

        ClockMsg clockMsg ->
            case Maybe.map (Clock.update clockMsg) model.clock of
                Just ( clock, effect ) ->
                    ( { model | clock = Just clock }, performClock model.key effect )

                Nothing ->
                    ( model, Cmd.none )


{-| The clock's address means nothing without a clock, as after a reload.
-}
show : Route -> Model -> ( Model, Cmd Msg )
show route model =
    if route /= Route.Clock then
        ( { model | route = route, clock = Nothing }, Cmd.none )

    else if model.clock == Nothing then
        ( { model | route = Route.Today }, Nav.replaceUrl model.key (Route.toHref Route.Today) )

    else
        ( { model | route = route }, Cmd.none )


startClock : Format -> List Movement -> Model -> ( Model, Cmd Msg )
startClock format movements model =
    ( { model | clock = Just (Clock.init format movements) }
    , Nav.pushUrl model.key (Route.toHref Route.Clock)
    )


performTimer : Timer.Effect -> Model -> ( Model, Cmd Msg )
performTimer effect model =
    case effect of
        Timer.NoEffect ->
            ( model, Cmd.none )

        Timer.StartClock format ->
            startClock format [] model


performImport : Import.Effect -> Model -> ( Model, Cmd Msg )
performImport effect model =
    case effect of
        Import.NoEffect ->
            ( model, Cmd.none )

        Import.StartClock workout ->
            startClock workout.format workout.movements model


performClock : Nav.Key -> Clock.Effect -> Cmd msg
performClock key effect =
    case effect of
        Clock.NoEffect ->
            Cmd.none

        Clock.PlayCue cue ->
            Backend.playCue (cueName cue)

        Clock.Leave ->
            Nav.back key 1


cueName : Cue -> String
cueName cue =
    case cue of
        Countdown ->
            "countdown"

        Go ->
            "go"

        RestNow ->
            "rest"

        Finished ->
            "finished"


view : Model -> Browser.Document Msg
view model =
    { title = "Coach"
    , body =
        -- Keyed, so that every screen starts scrolled to its top.
        [ Keyed.node "div"
            [ Attr.class "min-h-0 flex-1 overflow-y-auto" ]
            [ ( Route.toHref model.route, viewScreen model ) ]
        , if model.route == Route.Clock then
            Html.text ""

          else
            viewTabs model.route
        ]
    }


viewScreen : Model -> Html Msg
viewScreen model =
    case model.route of
        Route.Today ->
            withLibrary model <|
                \library ->
                    case model.day of
                        Just day ->
                            Today.view day library model.today |> Html.map TodayMsg

                        Nothing ->
                            Html.text ""

        Route.Workouts ->
            withLibrary model Workouts.viewList

        Route.Workout id ->
            withLibrary model <|
                \library ->
                    case Library.workout id library of
                        Just workout ->
                            Workouts.viewBriefing { onStart = WorkoutStarted workout } workout

                        Nothing ->
                            viewNotFound

        Route.Import ->
            withLibrary model <|
                \library -> Import.view library.exercises model.import_ |> Html.map ImportMsg

        Route.Exercises ->
            withLibrary model (.exercises >> Exercises.viewList)

        Route.Exercise id ->
            withLibrary model (Library.exercise id >> Maybe.map Exercises.viewExercise >> Maybe.withDefault viewNotFound)

        Route.Timer ->
            Timer.view model.timer |> Html.map TimerMsg

        Route.Clock ->
            model.clock
                |> Maybe.map (Clock.view >> Html.map ClockMsg)
                |> Maybe.withDefault (Html.text "")


withLibrary : Model -> (Library -> Html Msg) -> Html Msg
withLibrary model viewLoaded =
    case model.library of
        Loading ->
            Screen.view "Coach" [ Screen.message "Loading workouts…" ]

        Loaded library ->
            viewLoaded library

        Unavailable ->
            Screen.view "Coach"
                [ Screen.message "The workouts could not be loaded."
                , Button.primary { label = "Try again", onPress = LibraryRequested }
                ]


viewNotFound : Html msg
viewNotFound =
    Screen.view "Not found" [ Screen.message "This is not in the app any more." ]


viewTabs : Route -> Html msg
viewTabs current =
    Html.nav [ Attr.class "grid grid-cols-4 border-t border-line bg-card" ]
        ([ ( Route.Today, "Today" )
         , ( Route.Workouts, "Workouts" )
         , ( Route.Timer, "Timer" )
         , ( Route.Exercises, "Exercises" )
         ]
            |> List.map
                (\( route, label ) ->
                    Html.a
                        (Attr.href (Route.toHref route)
                            :: Attr.class "flex min-h-14 items-center justify-center text-sm font-semibold"
                            :: (if tabOf current == route then
                                    [ Attr.class "text-accent underline underline-offset-8", Attr.attribute "aria-current" "page" ]

                                else
                                    [ Attr.class "text-ink-soft" ]
                               )
                        )
                        [ Html.text label ]
                )
        )


tabOf : Route -> Route
tabOf route =
    case route of
        Route.Workout _ ->
            Route.Workouts

        Route.Import ->
            Route.Workouts

        Route.Exercise _ ->
            Route.Exercises

        _ ->
            route
