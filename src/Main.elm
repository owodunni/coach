module Main exposing (Flags, Model, Msg, Sheet, main)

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
import Library.Page as Library
import Random
import Route exposing (Route)
import Settings.Look as Look exposing (Look)
import Settings.Page as Settings
import Settings.Wear as Wear
import Task
import Time
import Timer.Page as Timer
import Today.Page as Today
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Screen as Screen
import Url exposing (Url)
import Wiki.Contents as Contents
import Wiki.Library
import Wiki.Links exposing (Links)
import Wiki.Page as Wiki
import Workouts.Filter as Filter
import Workouts.FilterSheet as FilterSheet
import Workouts.Library
import Workouts.ListPage as WorkoutList
import Workouts.Page as Briefing
import Workouts.Workout exposing (Workout)


type alias Model =
    { key : Nav.Key
    , route : Route
    , sheet : Sheet
    , date : Maybe Date
    , today : Today.Model
    , filterSheet : FilterSheet.Model
    , workoutList : WorkoutList.Model
    , briefing : Briefing.Model
    , timer : Timer.Model
    , library : Library.Model
    , clock : Maybe Clock.Model
    , notice : Maybe Notice
    , running : Maybe Running
    , look : Look
    }


{-| The address says whether a sheet is open. Closing one goes back in the history, which takes a moment.
Until then the sheet stays, so that a tap does not land on what is under it.
-}
type Sheet
    = NoSheet
    | SheetOpen
    | SheetClosing


type alias Flags =
    { appearance : Maybe String
    , theme : Maybe String
    }


type Msg
    = LinkClicked Browser.UrlRequest
    | UrlChanged Url
    | DateMayHaveChanged
    | DateRead Date
    | FilterMsg FilterSheet.Msg
    | WorkoutListMsg WorkoutList.Msg
    | WorkoutPicked Workout
    | BriefingMsg Briefing.Msg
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
                , sheet = NoSheet
                , date = Nothing
                , today = Today.init
                , filterSheet = FilterSheet.init
                , workoutList = WorkoutList.init
                , briefing = Briefing.init
                , timer = Timer.init
                , library = Library.init
                , clock = Nothing
                , notice = Nothing
                , running = Nothing
                , look = Look.fromIds flags
                }
    in
    ( model
    , Cmd.batch
        [ if Route.hasSheet url then
            -- As after a reload. There may be nothing to go back to when the sheet closes, so it does not open.
            Nav.replaceUrl key (Route.toHref (Route.fromUrl url))

          else
            showRoute
        , readDate
        ]
    )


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
            ( model
            , if model.sheet == NoSheet then
                Nav.pushUrl model.key (Url.toString url)

              else
                -- Going back leads to the screen, not to its sheet.
                Nav.replaceUrl model.key (Url.toString url)
            )

        LinkClicked (Browser.External href) ->
            ( model, Nav.load href )

        UrlChanged url ->
            show (Route.fromUrl url)
                { model
                    | sheet =
                        case ( Route.hasSheet url, model.sheet ) of
                            ( False, _ ) ->
                                NoSheet

                            -- Nav.back first reports the address it is leaving. That does not open the sheet again.
                            ( True, SheetClosing ) ->
                                SheetClosing

                            ( True, _ ) ->
                                SheetOpen
                }

        DateMayHaveChanged ->
            ( model, readDate )

        DateRead date ->
            ( if model.date == Just date then
                model

              else
                { model | date = Just date, today = Today.init }
            , Cmd.none
            )

        FilterMsg filterMsg ->
            updateFilter filterMsg model

        WorkoutListMsg listMsg ->
            let
                ( workoutList, effect ) =
                    WorkoutList.update listMsg model.workoutList
            in
            performWorkoutList effect { model | workoutList = workoutList }

        WorkoutPicked workout ->
            ( model, Nav.pushUrl model.key (Route.toHref (Route.Workout workout.id)) )

        BriefingMsg briefingMsg ->
            let
                ( briefing, effect ) =
                    Briefing.update briefingMsg model.briefing
            in
            performBriefing effect { model | briefing = briefing }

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


{-| Another filter starts from the day's own workout again.
-}
updateFilter : FilterSheet.Msg -> Model -> ( Model, Cmd Msg )
updateFilter msg model =
    let
        ( filterSheet, effect ) =
            FilterSheet.update msg model.filterSheet
    in
    performFilter effect
        { model
            | filterSheet = filterSheet
            , today =
                if filterSheet.filter == model.filterSheet.filter then
                    model.today

                else
                    Today.init
        }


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


openSheet : Model -> ( Model, Cmd Msg )
openSheet model =
    ( model, Nav.pushUrl model.key (Route.toSheetHref model.route) )


{-| A swipe says so several times, and must go back only once.
-}
closeSheet : Model -> ( Model, Cmd Msg )
closeSheet model =
    if model.sheet == SheetOpen then
        ( { model | sheet = SheetClosing }, Nav.back model.key 1 )

    else
        ( model, Cmd.none )


performFilter : FilterSheet.Effect -> Model -> ( Model, Cmd Msg )
performFilter effect model =
    case effect of
        FilterSheet.NoEffect ->
            ( model, Cmd.none )

        FilterSheet.OpenSheet ->
            openSheet model

        FilterSheet.CloseSheet ->
            closeSheet model


performWorkoutList : WorkoutList.Effect -> Model -> ( Model, Cmd Msg )
performWorkoutList effect model =
    case effect of
        WorkoutList.NoEffect ->
            ( model, Cmd.none )

        WorkoutList.OpenOneOf ( first, others ) ->
            ( model, Random.generate WorkoutPicked (Random.uniform first others) )

        WorkoutList.ClearFilter ->
            updateFilter FilterSheet.Cleared model


performBriefing : Briefing.Effect -> Model -> ( Model, Cmd Msg )
performBriefing effect model =
    case effect of
        Briefing.NoEffect ->
            ( model, Cmd.none )

        Briefing.OpenSheet ->
            openSheet model

        Briefing.CloseSheet ->
            closeSheet model

        Briefing.StartClock attempts ->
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
        [ viewBehindStatusBar model.route

        -- Keyed, so that every screen starts scrolled to its top.
        , Keyed.node "div"
            [ Attr.class "min-h-0 flex-1 overflow-y-auto safe-area-sides" ]
            [ ( Route.toHref model.route, Html.div [ Attr.class "h-full" ] [ viewCorners model, viewScreen model ] ) ]
        , if model.sheet == NoSheet then
            Html.text ""

          else
            viewSheet model
        , if model.route == Route.Clock then
            Html.text ""

          else
            Html.div [ Attr.class "material-bar" ]
                [ Banner.view { onClose = NoticeClosed, onUpdate = UpdateAccepted } model.notice
                , viewTabs model.route
                ]
        ]
    }


{-| Today and the list of workouts share one filter.
-}
viewSheet : Model -> Html Msg
viewSheet model =
    case model.route of
        Route.Today ->
            FilterSheet.viewSheet wikiLinks
                { whenNotSet = Just Filter.init
                , found = List.length (WorkoutOfTheDay.fitting model.filterSheet.filter Workouts.Library.all)
                }
                model.filterSheet
                |> Html.map FilterMsg

        Route.Workouts ->
            FilterSheet.viewSheet wikiLinks
                { whenNotSet = Nothing
                , found = List.length (WorkoutList.found model.filterSheet.filter Workouts.Library.all model.workoutList)
                }
                model.filterSheet
                |> Html.map FilterMsg

        Route.Workout id ->
            Workouts.Library.find id
                |> Maybe.map (\workout -> Briefing.viewSheet wikiLinks workout model.briefing |> Html.map BriefingMsg)
                |> Maybe.withDefault (Html.text "")

        _ ->
            Html.text ""


viewCorners : Model -> Html Msg
viewCorners { route, filterSheet } =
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
                [ if route == Route.Today || route == Route.Workouts then
                    FilterSheet.viewButton filterSheet |> Html.map FilterMsg

                  else if tabOf route == Just route then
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


{-| Stays when the screen scrolls, so that no text runs through the time and the icons of the phone.
-}
viewBehindStatusBar : Route -> Html msg
viewBehindStatusBar route =
    Html.div
        [ Attr.class "h-status-bar shrink-0"
        , Attr.class
            (if isOnHero route then
                "bg-hero"

             else
                "bg-surface"
            )
        ]
        []


isOnHero : Route -> Bool
isOnHero route =
    case route of
        Route.Wiki ->
            True

        Route.Article id ->
            Wiki.Library.find id /= Nothing

        _ ->
            False


viewScreen : Model -> Html Msg
viewScreen model =
    case model.route of
        Route.Today ->
            model.date
                |> Maybe.map (\date -> Today.view wikiLinks date model.filterSheet.filter Workouts.Library.all model.today |> Html.map TodayMsg)
                |> Maybe.withDefault (Html.text "")

        Route.Workouts ->
            WorkoutList.view wikiLinks model.filterSheet.filter Workouts.Library.all model.workoutList |> Html.map WorkoutListMsg

        Route.Workout id ->
            Workouts.Library.find id
                |> Maybe.map (\workout -> Briefing.viewBriefing wikiLinks workout model.briefing |> Html.map BriefingMsg)
                |> Maybe.withDefault viewNotFound

        Route.Library ->
            Library.view Wiki.Library.contents model.library |> Html.map LibraryMsg

        Route.Exercise id ->
            Exercises.Library.find id
                |> Maybe.map (Exercises.view wikiLinks Workouts.Library.all)
                |> Maybe.withDefault viewNotFound

        Route.Timer ->
            Timer.view wikiLinks model.timer |> Html.map TimerMsg

        Route.Wiki ->
            Wiki.viewIntroduction Wiki.Library.contents

        Route.Article id ->
            Wiki.Library.find id
                |> Maybe.map (Wiki.viewArticle Wiki.Library.contents)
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
    Contents.links Wiki.Library.contents


viewNotFound : Html msg
viewNotFound =
    Screen.view (Html.text "Not found") [ Screen.message [ Html.text "This is not in the app any more." ] ]


viewTabs : Route -> Html msg
viewTabs current =
    Html.nav [ Attr.class "flex" ]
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
