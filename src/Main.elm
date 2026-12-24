module Main exposing (Flags, Model, Msg, main)

import Browser
import Browser.Navigation as Nav
import Builds.Banner as Banner
import Builds.Notice exposing (Notice)
import Builds.Running exposing (Running)
import Builds.Shell as Shell
import Clock.Page as Clock
import Clock.Sound as Sound
import Date exposing (Date)
import Exercises.Library
import Exercises.Page as Exercises
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Keyed as Keyed
import Import.Page as Import
import Library.Page as Library
import Route exposing (Route)
import Settings.Look as Look exposing (Look)
import Settings.Page as Settings
import Settings.Wear as Wear
import Task
import Time
import Timer.Page as Timer
import Today.Page as Today
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Screen as Screen
import Url exposing (Url)
import Wiki.Contents as Contents exposing (Contents)
import Wiki.Examples
import Wiki.Library
import Wiki.Links exposing (Links)
import Wiki.Page as Wiki
import Workouts.Library
import Workouts.Page as Workouts


type alias Model =
    { key : Nav.Key
    , route : Route
    , date : Maybe Date
    , today : Today.Model
    , workouts : Workouts.Model
    , timer : Timer.Model
    , library : Library.Model
    , clock : Maybe Clock.Model
    , notice : Maybe Notice
    , running : Maybe Running
    , look : Look
    }


type alias Flags =
    { appearance : Maybe String
    , theme : Maybe String
    }


type Msg
    = LinkClicked Browser.UrlRequest
    | UrlChanged Url
    | DateMayHaveChanged
    | DateRead Date
    | WorkoutsMsg Workouts.Msg
    | TodayMsg Today.Msg
    | TimerMsg Timer.Msg
    | LibraryMsg Library.Msg
    | ClockMsg Clock.Msg
    | NoticeReceived (Maybe Notice)
    | NoticeClosed
    | RunningReceived (Maybe Running)
    | PreviewLeft
    | PreviewOpened String
    | PreviewForgotten String
    | UpdateAccepted
    | LookChosen Look
    | BackPressed


main : Program Flags Model Msg
main =
    Browser.application
        { init = init
        , update = update
        , view = view
        , subscriptions = subscriptions
        , onUrlRequest = LinkClicked
        , onUrlChange = UrlChanged
        }


init : Flags -> Url -> Nav.Key -> ( Model, Cmd Msg )
init flags url key =
    let
        ( model, showRoute ) =
            show (Route.fromUrl url)
                { key = key
                , route = Route.Today
                , date = Nothing
                , today = Today.init
                , workouts = Workouts.init
                , timer = Timer.init
                , library = Library.init
                , clock = Nothing
                , notice = Nothing
                , running = Nothing
                , look = Look.fromIds flags
                }
    in
    ( model, Cmd.batch [ showRoute, readDate ] )


readDate : Cmd Msg
readDate =
    Task.perform DateRead Date.today


subscriptions : Model -> Sub Msg
subscriptions model =
    Sub.batch
        [ -- Android keeps the app alive overnight, and tomorrow has its own workout.
          Time.every (60 * 1000) (\_ -> DateMayHaveChanged)
        , Shell.notices NoticeReceived
        , Shell.running RunningReceived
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
            show (Route.fromUrl url) { model | workouts = Workouts.leave model.workouts }

        DateMayHaveChanged ->
            ( model, readDate )

        DateRead date ->
            ( { model | date = Just date }, Cmd.none )

        WorkoutsMsg workoutsMsg ->
            let
                ( workouts, effect ) =
                    Workouts.update workoutsMsg model.workouts
            in
            performWorkouts effect { model | workouts = workouts }

        TodayMsg todayMsg ->
            ( { model | today = Today.update todayMsg model.today }, Cmd.none )

        TimerMsg timerMsg ->
            let
                ( timer, effect ) =
                    Timer.update timerMsg model.timer
            in
            performTimer effect { model | timer = timer }

        LibraryMsg libraryMsg ->
            ( { model | library = Library.update libraryMsg model.library }, Cmd.none )

        ClockMsg clockMsg ->
            case Maybe.map (Clock.update clockMsg) model.clock of
                Just ( clock, effect ) ->
                    ( { model | clock = Just clock }, performClock model.key effect )

                Nothing ->
                    ( model, Cmd.none )

        NoticeReceived notice ->
            ( { model | notice = notice }, Cmd.none )

        NoticeClosed ->
            ( { model | notice = Nothing }, Cmd.none )

        RunningReceived running ->
            ( { model | running = running }, Cmd.none )

        PreviewLeft ->
            ( model, Shell.leavePreview )

        PreviewOpened name ->
            ( model, Shell.open name )

        PreviewForgotten name ->
            ( model, Shell.forget name )

        UpdateAccepted ->
            ( model, Shell.updateNow )

        LookChosen look ->
            ( { model | look = look }, Wear.wear look )

        BackPressed ->
            ( model, Nav.back model.key 1 )


{-| The clock's address means nothing without a clock, as after a reload. One that is over stays, so
that you can read about your score in the wiki and come back to it.
-}
show : Route -> Model -> ( Model, Cmd Msg )
show route model =
    if route /= Route.Clock then
        ( { model
            | route = route
            , clock =
                if model.clock |> Maybe.map Clock.isOver |> Maybe.withDefault False then
                    model.clock

                else
                    Nothing
          }
        , Cmd.none
        )

    else if model.clock == Nothing then
        ( { model | route = Route.Today }, Nav.replaceUrl model.key (Route.toHref Route.Today) )

    else
        ( { model | route = route }, Cmd.none )


startClock : Clock.Model -> Model -> ( Model, Cmd Msg )
startClock clock model =
    ( { model | clock = Just clock }, Nav.pushUrl model.key (Route.toHref Route.Clock) )


performWorkouts : Workouts.Effect -> Model -> ( Model, Cmd Msg )
performWorkouts effect model =
    case effect of
        Workouts.NoEffect ->
            ( model, Cmd.none )

        Workouts.StartClock attempts ->
            startClock (Clock.runBlocks attempts) model


performTimer : Timer.Effect -> Model -> ( Model, Cmd Msg )
performTimer effect model =
    case effect of
        Timer.NoEffect ->
            ( model, Cmd.none )

        Timer.StartClock format ->
            startClock (Clock.runTimer format) model


performClock : Nav.Key -> Clock.Effect -> Cmd msg
performClock key effect =
    case effect of
        Clock.NoEffect ->
            Cmd.none

        Clock.PlayCue cue ->
            Sound.play cue

        Clock.Leave ->
            Nav.back key 1


view : Model -> Browser.Document Msg
view model =
    { title = "Coach"
    , body =
        -- Keyed, so that every screen starts scrolled to its top.
        [ Keyed.node "div"
            [ Attr.class "min-h-0 flex-1 overflow-y-auto" ]
            [ ( Route.toHref model.route, Html.div [ Attr.class "h-full" ] [ viewCorners model.route, viewScreen model ] ) ]
        , if model.route == Route.Clock then
            Html.text ""

          else
            Html.div []
                [ Banner.view { onClose = NoticeClosed, onUpdate = UpdateAccepted } model.notice
                , if hasTabs model.route then
                    viewTabs model.route

                  else
                    Html.text ""
                ]
        ]
    }


{-| What every screen has beside its title, except the clock.
-}
viewCorners : Route -> Html Msg
viewCorners route =
    if route == Route.Clock then
        Html.text ""

    else
        Html.header
            [ Attr.class "relative z-10 mx-auto h-0 max-w-page"
            , Attr.class
                (if isOnHero route then
                    "text-on-hero"

                 else
                    "text-ink"
                )
            ]
            [ Html.div [ Attr.class "absolute top-1 left-1" ]
                [ if tabOf route == Just route then
                    Html.text ""

                  else
                    Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed }
                ]
            , Html.div [ Attr.class "absolute top-1 right-1" ]
                [ if route == Route.Settings then
                    Html.text ""

                  else
                    Link.icon { label = "Settings", icon = Icon.gear, href = Route.toHref Route.Settings }
                ]
            ]


isOnHero : Route -> Bool
isOnHero route =
    case route of
        Route.Wiki ->
            True

        Route.Article _ ->
            True

        _ ->
            False


viewScreen : Model -> Html Msg
viewScreen model =
    case model.route of
        Route.Today ->
            model.date
                |> Maybe.map (\date -> Today.view wikiLinks date Workouts.Library.all model.today |> Html.map TodayMsg)
                |> Maybe.withDefault (Html.text "")

        Route.Workouts ->
            Workouts.viewList wikiLinks Workouts.Library.all

        Route.Workout id ->
            Workouts.Library.find id
                |> Maybe.map (\workout -> Workouts.viewBriefing wikiLinks workout model.workouts |> Html.map WorkoutsMsg)
                |> Maybe.withDefault viewNotFound

        Route.Import ->
            Import.view wikiLinks

        Route.Library ->
            Library.view wiki model.library |> Html.map LibraryMsg

        Route.Exercise id ->
            Exercises.Library.find id
                |> Maybe.map (Exercises.view wikiLinks Workouts.Library.all)
                |> Maybe.withDefault viewNotFound

        Route.Timer ->
            Timer.view wikiLinks model.timer |> Html.map TimerMsg

        Route.Wiki ->
            Wiki.viewIntroduction wiki

        Route.Article id ->
            Wiki.Library.find id
                |> Maybe.map (Wiki.viewArticle wiki)
                |> Maybe.withDefault viewNotFound

        Route.Clock ->
            model.clock
                |> Maybe.map (Clock.view wikiLinks >> Html.map ClockMsg)
                |> Maybe.withDefault (Html.text "")

        Route.Settings ->
            Settings.view wikiLinks
                { onChooseLook = LookChosen
                , onLeavePreview = PreviewLeft
                , onOpenPreview = PreviewOpened
                , onForgetPreview = PreviewForgotten
                }
                model.look
                model.running


wikiLinks : Links Route
wikiLinks =
    Contents.links wiki


wiki : Contents
wiki =
    { introduction = Wiki.Examples.introduction
    , sections = Wiki.Library.sections
    , exercises = Exercises.Library.all
    }


viewNotFound : Html msg
viewNotFound =
    Screen.view (Html.text "Not found") [ Screen.message [ Html.text "This is not in the app any more." ] ]


{-| The way to the clock takes their place in a briefing.
-}
hasTabs : Route -> Bool
hasTabs route =
    case route of
        Route.Workout id ->
            Workouts.Library.find id == Nothing

        _ ->
            True


viewTabs : Route -> Html msg
viewTabs current =
    Html.nav [ Attr.class "flex material-bar" ]
        ([ { tab = Route.Today, label = "Today", icon = Icon.calendar }
         , { tab = Route.Workouts, label = "Workouts", icon = Icon.clipboard }
         , { tab = Route.Timer, label = "Timer", icon = Icon.stopwatch }
         , { tab = Route.Library, label = "Library", icon = Icon.book }
         ]
            |> List.map (\{ tab, label, icon } -> viewTab { isCurrent = tabOf current == Just tab, href = Route.toHref tab, label = label, icon = icon })
        )


viewTab : { isCurrent : Bool, href : String, label : String, icon : Html msg } -> Html msg
viewTab { isCurrent, href, label, icon } =
    Html.a
        (Attr.href href
            :: Attr.class "flex min-h-tab flex-1 items-center justify-center"
            :: Attr.attribute "aria-label" label
            :: (if isCurrent then
                    [ Attr.attribute "aria-current" "page" ]

                else
                    []
               )
        )
        [ Html.span
            [ Attr.class "rounded-tab px-5 py-1.5"
            , Attr.class
                (if isCurrent then
                    "tab-chosen"

                 else
                    "text-ink-soft"
                )
            ]
            [ icon ]
        ]


{-| The settings have no tab: you reach them from inside the other screens.
-}
tabOf : Route -> Maybe Route
tabOf route =
    case route of
        Route.Today ->
            Just Route.Today

        Route.Workouts ->
            Just Route.Workouts

        Route.Workout _ ->
            Just Route.Workouts

        Route.Import ->
            Just Route.Workouts

        Route.Timer ->
            Just Route.Timer

        Route.Library ->
            Just Route.Library

        Route.Exercise _ ->
            Just Route.Library

        Route.Wiki ->
            Just Route.Library

        Route.Article _ ->
            Just Route.Library

        Route.Settings ->
            Nothing

        Route.Clock ->
            Nothing
