module Main exposing (Ahead, Flags, ListedFrom, Model, Msg, SaveProblem, Undo, main)

import Address exposing (Address, Beside(..))
import Blocks.AddToToday as AddToToday
import Blocks.ListPage as BlockList
import Blocks.Page as Blocks
import Browser
import Browser.Dom as Dom
import Browser.Events
import Browser.Navigation as Nav
import Builds.Banner as Banner
import Builds.Notice exposing (Notice(..))
import Builds.Running exposing (Running)
import Builds.Shell as Shell
import Clock.Clock as Clock exposing (Clock)
import Clock.Notification exposing (Notification)
import Clock.Page as ClockPage
import Clock.Phone as Phone
import Clock.Sound as Sound
import Date exposing (Date)
import Distinct
import Exercises.EquipmentLibrary
import Exercises.Exercise exposing (Exercise)
import Exercises.Filter exposing (Among(..))
import Exercises.Library
import Exercises.Page as Exercises
import Frame
import Html exposing (Html)
import Html.Attributes as Attr
import Id exposing (ExerciseId, Id, WorkoutId)
import Introduction.Page as Introduction
import Introduction.Step as Step exposing (Step)
import Json.Encode exposing (Value)
import Library.Available as Available exposing (Available)
import Library.Collection as Collection exposing (Collection)
import Library.EntryList as EntryList
import Library.Own exposing (Own)
import Library.Page as Library
import Library.Replacing as Replacing exposing (Replacing)
import Library.Storage as Storage
import Navigation exposing (Navigation, Pane)
import NonEmpty
import Preferences.Explanation as Explanation exposing (Explanation)
import Preferences.ExplanationView as ExplanationView
import Preferences.Preference as Preference exposing (Choosable, Preference(..), Preferences, WhenTakenBack(..))
import Preferences.PreferenceView as PreferenceView exposing (Choosing)
import Profile.Page as Profile
import Random
import Remembered exposing (Remembered)
import Route exposing (Route)
import Settings.Look as Look exposing (Look)
import Settings.Page as Settings
import Settings.Wear as Wear
import Task
import Time
import Timer.Page as Timer
import Today.Choices as Choices exposing (Choices)
import Today.History as History exposing (History)
import Today.Page as Today
import Today.WorkoutOfTheDay as WorkoutOfTheDay exposing (Recommendations)
import UI.Button as Button
import UI.DeleteQuestion as DeleteQuestion
import UI.Icon as Icon
import UI.Link as Link
import UI.Optional as Optional
import UI.Screen as Screen
import UI.Sheet as Sheet
import UI.Toast as Toast exposing (Toasts)
import Url exposing (Url)
import Wiki.Library
import Wiki.Page as Wiki
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.EarlierResults as EarlierResults exposing (EarlierResults)
import Workouts.Favourites as Favourites
import Workouts.Filter as Filter exposing (Filter)
import Workouts.FilterSheet as FilterSheet
import Workouts.Library
import Workouts.ListPage as WorkoutList
import Workouts.Listed as Listed exposing (Listed)
import Workouts.Page as Briefing
import Workouts.Remix as Remix
import Workouts.Results as Results exposing (Results)
import Workouts.Set exposing (Possible)
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutView as WorkoutView


type alias Model =
    { key : Nav.Key
    , navigation : Navigation
    , askingToDelete : Maybe Route
    , available : Available
    , unsaved : Storage.Unsaved
    , saveProblem : Maybe SaveProblem
    , date : Maybe Date
    , ahead : Maybe Ahead
    , choices : Maybe Choices
    , history : Maybe History
    , results : Maybe Results
    , earlier : Remembered { results : Maybe Results, exercises : List Exercise, retired : List Exercise } EarlierResults
    , recommendations : Recommendations
    , today : Today.Model
    , filterSheet : FilterSheet.Model
    , preferences : Preferences
    , explained : Explanation.Seen
    , pressedFirst : Maybe Explanation.Pressed
    , workoutList : WorkoutList.Model
    , listedWorkouts : Remembered ListedFrom WorkoutList.Workouts
    , blockList : BlockList.Model
    , briefing : Briefing.Model
    , toasts : Toasts Undo
    , timer : Timer.Model
    , wiki : Wiki.Model
    , library : Library.Model
    , introducedExercises : EntryList.Model
    , clock : Maybe Clock
    , stoppedClock : Maybe Clock
    , nextClock : Maybe Clock
    , clockDate : Maybe Date
    , onPhone : Maybe Notification
    , notice : Maybe Notice
    , running : Maybe Running
    , look : Look
    }


type alias ListedFrom =
    { workouts : List Listed, exercises : List Exercise, filter : Maybe Filter, avoided : List ExerciseId }


type Undo
    = UndoRemoval { ownBefore : Own, back : Replacing }
    | UndoPreference { preferences : Preferences, choices : Maybe Choices, today : Today.Model }


{-| Only a preview can go to the days ahead. Nothing of them is saved, because on a phone a preview shares its files with Coach.
-}
type alias Ahead =
    { days : Int, before : { choices : Maybe Choices, history : Maybe History, results : Maybe Results, today : Today.Model } }


type alias Flags =
    { look : { appearance : Maybe String, theme : Maybe String, platform : Maybe String }
    , saved : Value
    , window : Navigation.Window
    }


type SaveProblem
    = PhoneCannotSave
    | ResultsCannotBeRead
    | OwnCannotBeRead


type Msg
    = LinkClicked Browser.UrlRequest
    | ScrolledTo Pane Float
    | UrlChanged Url
    | Resized Navigation.Window
    | DateMayHaveChanged
    | DateRead Date
    | FilterMsg FilterSheet.Msg
    | PreferenceToggled Choosable Preference
    | UndoPressed Undo
    | ToastEnded
    | ExercisesPressed Among
    | AvoidedBlocksPressed
    | AvoidedWorkoutsPressed
    | WorkoutListMsg WorkoutList.Msg
    | WorkoutPicked Workout
    | BlockListMsg BlockList.Msg
    | AddToTodayMsg AddToToday.Msg
    | BriefingMsg Briefing.Msg
    | TodayMsg Today.Msg
    | TimerMsg Timer.Msg
    | WikiMsg Wiki.Msg
    | LibraryMsg Library.Msg
    | ClockMsg ClockPage.Msg
    | BackToClockPressed
    | NextClockPressed Clock
    | NoticeReceived Notice
    | NoticeClosed
    | RunningReceived Running
    | NextDayPressed
    | BackToTodayPressed
    | PreviewLeft
    | PreviewOpened String
    | PreviewForgotten String
    | UpdateAccepted
    | LookChosen Look
    | BackPressed
    | ClosePressed
    | ExplanationClosed
    | ProfilePressed
    | Focused
    | IntroductionStepDone Step
    | IntroducedExercisesMsg EntryList.Msg
    | PreferenceToggledInList WhenTakenBack Choosable Preference
    | IntroductionClosed
    | LibraryDownloaded Value
    | SaveFailed
    | SaveFailureClosed
    | DeletePressed Route
    | DeleteCancelled
    | DeleteConfirmed Route


main : Program Flags Model Msg
main =
    Browser.application
        { init = \flags url key -> init flags url key |> Tuple.mapFirst (refreshWorkoutList >> refreshEarlier)
        , update = \msg model -> update msg model |> Tuple.mapFirst (refreshWorkoutList >> refreshEarlier) |> saveOnce |> tellPhone |> hideBarsBehindClock { before = model }
        , view = view
        , subscriptions = subscriptions
        , onUrlRequest = LinkClicked
        , onUrlChange = UrlChanged
        }


init : Flags -> Url -> Nav.Key -> ( Model, Cmd Msg )
init flags url key =
    let
        saved : Storage.Saved
        saved =
            Storage.decodeSaved Exercises.EquipmentLibrary.all flags.saved

        preferences : Preferences
        preferences =
            saved.preferences |> Maybe.withDefault Preference.none

        library : Collection
        library =
            saved.library
                |> Maybe.withDefault
                    { equipment = Exercises.EquipmentLibrary.all
                    , exercises = Exercises.Library.all
                    , blocks = Workouts.Library.blocks
                    , workouts = Workouts.Library.all
                    , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
                    }

        ( navigation, steps ) =
            Navigation.init { window = flags.window, isFirstLaunch = Storage.isFirstLaunch saved } (Address.fromUrl url)
    in
    ( { key = key
      , navigation = navigation
      , askingToDelete = Nothing
      , available = Available.from { downloaded = library, own = saved.own, preferences = preferences, wiki = Wiki.Library.contents }
      , unsaved = Storage.nothingUnsaved
      , saveProblem =
            if saved.results == Nothing then
                Just ResultsCannotBeRead

            else
                Nothing
      , date = Nothing
      , ahead = Nothing
      , choices = saved.choices
      , history = saved.history
      , results = saved.results
      , earlier = Remembered.notYet EarlierResults.none
      , recommendations = WorkoutOfTheDay.notYet
      , today = Today.init
      , filterSheet = FilterSheet.init saved.filter
      , preferences = preferences
      , explained = saved.explained |> Maybe.withDefault Explanation.none
      , pressedFirst = Nothing
      , workoutList = WorkoutList.init
      , listedWorkouts = Remembered.notYet { all = [], fitting = [] }
      , blockList = BlockList.init
      , toasts = Toast.none
      , briefing = Briefing.init
      , timer = Timer.init
      , wiki = Wiki.init
      , library = Library.init
      , introducedExercises = EntryList.init
      , clock = Nothing
      , stoppedClock = Nothing
      , nextClock = Nothing
      , clockDate = Nothing
      , onPhone = Nothing
      , notice = Nothing
      , running = Nothing
      , look = Look.fromIds flags.look
      }
    , Cmd.batch (readDate :: List.map (perform key) steps)
    )


readDate : Cmd Msg
readDate =
    Task.perform DateRead Date.today


subscriptions : Model -> Sub Msg
subscriptions model =
    Sub.batch
        [ -- Android keeps the app alive overnight, and tomorrow has its own workout.
          Time.every (60 * 1000) (\_ -> DateMayHaveChanged)
        , Browser.Events.onResize (\width height -> Resized { width = width, height = height })
        , Shell.notices NoticeReceived
        , Shell.running RunningReceived
        , Storage.downloads LibraryDownloaded
        , Storage.failures SaveFailed
        , Phone.pauses (ClockPage.PausePressedOnPhone >> ClockMsg)
        , Phone.resumes (ClockPage.ResumePressedOnPhone >> ClockMsg)
        , Phone.roundsDone (ClockPage.RoundDonePressedOnPhone >> ClockMsg)
        , if model.clock |> Maybe.map Clock.needsTicks |> Maybe.withDefault False then
            Time.every 100 (ClockPage.Ticked >> ClockMsg)

          else
            Sub.none
        ]


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        LinkClicked (Browser.Internal url) ->
            case Route.fromUrl url of
                Route.Blocks ->
                    go (Navigation.follow Route.Blocks) { model | blockList = BlockList.showAll model.blockList }

                route ->
                    go (Navigation.follow route) model

        LinkClicked (Browser.External href) ->
            ( model, Nav.load href )

        ScrolledTo pane y ->
            ( { model | navigation = Navigation.scroll pane y model.navigation }, Cmd.none )

        UrlChanged url ->
            changeAddress (Address.fromUrl url) model

        Resized window ->
            ( { model | navigation = Navigation.resize window model.navigation }, Cmd.none )

        DateMayHaveChanged ->
            ( model, readDate )

        DateRead date ->
            showDay (Date.add Date.Days (model.ahead |> Maybe.map .days |> Maybe.withDefault 0) date) model

        NextDayPressed ->
            goAhead model

        BackToTodayPressed ->
            comeBackToToday model

        FilterMsg filterMsg ->
            unlessExplaining model (updateFilter filterMsg model)

        WorkoutListMsg listMsg ->
            WorkoutList.update listMsg model.workoutList |> performWith performWorkoutList (\workoutList -> { model | workoutList = workoutList })

        WorkoutPicked workout ->
            go (Navigation.follow (Route.Workout workout.id)) model

        BlockListMsg listMsg ->
            BlockList.update listMsg model.blockList |> performWith performBlockList (\blockList -> { model | blockList = blockList })

        AddToTodayMsg addMsg ->
            changeToday addMsg model

        BriefingMsg briefingMsg ->
            Briefing.update briefingMsg model.briefing |> performWith performBriefing (\briefing -> { model | briefing = briefing })

        TodayMsg todayMsg ->
            let
                showNext : Model -> ( Model, Cmd Msg )
                showNext before =
                    ( { before | today = Today.update todayMsg before.today }, Cmd.none )
                        |> changeChoices Choices.forgetChanged
                        |> recordToday

                next : ( Model, Cmd Msg )
                next =
                    showNext model
            in
            -- A new favourite can bring the workout that stayed further down the list.
            if Maybe.map .id (recommendedToday (Tuple.first next)) == Maybe.map .id (recommendedToday model) then
                next |> andThen showNext

            else
                next

        WikiMsg wikiMsg ->
            ( { model | wiki = Wiki.update wikiMsg model.wiki }, Cmd.none )

        TimerMsg timerMsg ->
            Timer.update timerMsg model.timer |> performWith performTimer (\timer -> { model | timer = timer })

        LibraryMsg libraryMsg ->
            Library.update libraryMsg model.library |> performWith performLibrary (\library -> { model | library = library })

        ClockMsg clockMsg ->
            case model.clock |> Maybe.map (\before -> ( before, ClockPage.update clockMsg before )) of
                Just ( before, ( clock, effect ) ) ->
                    performClock effect { model | clock = Just clock }
                        |> recordFinished model.clock
                        |> (if effect == ClockPage.Stop || Clock.hasMoreToSave { before = before } clock then
                                saveResult clock

                            else
                                identity
                           )

                Nothing ->
                    ( model, Cmd.none )

        BackToClockPressed ->
            go (Navigation.follow Route.Clock) model

        NextClockPressed clock ->
            runClock (Navigation.follow Route.Clock) clock model

        NoticeReceived notice ->
            ( { model | notice = Just notice }, Cmd.none )

        NoticeClosed ->
            ( { model | notice = Nothing }, Cmd.none )

        RunningReceived running ->
            ( { model | running = Just running }, Cmd.none )

        PreviewLeft ->
            ( model, Shell.closePreview () )

        PreviewOpened name ->
            ( model, Shell.openPreview name )

        PreviewForgotten name ->
            ( model, Shell.forgetPreview name )

        UpdateAccepted ->
            ( model, Shell.acceptUpdate () )

        LookChosen look ->
            ( { model | look = look }, Wear.wear look )

        BackPressed ->
            ( model, Nav.back model.key 1 )

        PreferenceToggled choosable preference ->
            togglePreference choosable preference model

        UndoPressed undo ->
            takeBack undo { model | toasts = Toast.close model.toasts }

        ToastEnded ->
            ( { model | toasts = Toast.close model.toasts }, Cmd.none )

        ExercisesPressed among ->
            go (Navigation.follow Route.Library) { model | library = Library.showOnly among model.library }

        AvoidedBlocksPressed ->
            go (Navigation.follow Route.Blocks) { model | blockList = BlockList.showAvoided }

        AvoidedWorkoutsPressed ->
            go (Navigation.follow Route.Workouts) { model | workoutList = WorkoutList.showAvoided }

        ClosePressed ->
            go Navigation.closeWhatIsOpen model

        -- A swipe reports it more than once, and the second time must not close the filter below.
        ExplanationClosed ->
            if isExplaining model then
                go Navigation.closeWhatIsOpen model

            else
                ( model, Cmd.none )

        Focused ->
            ( model, Cmd.none )

        IntroductionStepDone step ->
            go (Step.after step |> Maybe.map (Route.Introduction >> Navigation.follow) |> Maybe.withDefault Navigation.endIntroduction) model

        IntroducedExercisesMsg listMsg ->
            ( { model | introducedExercises = EntryList.update listMsg model.introducedExercises }, Cmd.none )

        PreferenceToggledInList whenTakenBack choosable preference ->
            togglePreferenceInList whenTakenBack choosable preference model

        IntroductionClosed ->
            go Navigation.endIntroduction model

        ProfilePressed ->
            go (Navigation.follow Route.Profile) model

        LibraryDownloaded download ->
            case Storage.readDownload Exercises.EquipmentLibrary.all download of
                Just library ->
                    ( { model | available = Available.withDownloaded library model.available } |> toSave (Storage.saveLibrary download)
                    , Cmd.none
                    )
                        |> recordToday

                Nothing ->
                    ( model, Cmd.none )

        SaveFailed ->
            ( { model | saveProblem = Just PhoneCannotSave }, Cmd.none )

        SaveFailureClosed ->
            ( { model | saveProblem = Nothing }, Cmd.none )

        DeletePressed route ->
            ( case whyNotDelete model route of
                Just reason ->
                    showToast reason Nothing model

                Nothing ->
                    { model | askingToDelete = Just route }
            , Cmd.none
            )

        DeleteCancelled ->
            ( { model | askingToDelete = Nothing }, Cmd.none )

        DeleteConfirmed route ->
            deleteOwn route model


performWith : (effect -> Model -> ( Model, Cmd Msg )) -> (page -> Model) -> ( page, effect ) -> ( Model, Cmd Msg )
performWith performEffect toModel ( page, effect ) =
    performEffect effect (toModel page)


toSave : (Storage.Unsaved -> Storage.Unsaved) -> Model -> Model
toSave save model =
    { model | unsaved = save model.unsaved }


saveOnce : ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
saveOnce ( model, cmd ) =
    ( { model | unsaved = Storage.nothingUnsaved }, Cmd.batch [ cmd, Storage.write model.unsaved ] )


tellPhone : ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
tellPhone ( model, cmd ) =
    let
        onPhone : Maybe Notification
        onPhone =
            model.clock |> Maybe.andThen (Clock.notification model.onPhone)
    in
    if onPhone == model.onPhone then
        ( model, cmd )

    else
        ( { model | onPhone = onPhone }, Cmd.batch [ Phone.show onPhone, cmd ] )


{-| Only while the list is there, as Today does not need it.
-}
refreshWorkoutList : Model -> Model
refreshWorkoutList ({ navigation, available } as model) =
    let
        fit : ListedFrom -> WorkoutList.Workouts
        fit { workouts, exercises, filter, avoided } =
            { all = workouts
            , fitting =
                filter
                    |> Maybe.map (\chosen -> Listed.fitting { filter = chosen, avoided = avoided, exercises = exercises } workouts)
                    |> Maybe.withDefault workouts
            }
    in
    if List.member Route.Workouts [ (Navigation.address navigation).screen, Address.front (Navigation.address navigation) ] then
        { model
            | listedWorkouts =
                Remembered.refresh fit
                    { workouts = available.listed
                    , exercises = available.collection.exercises
                    , filter = Filter.whenOn model.filterSheet.setting
                    , avoided = (Preference.avoided model.preferences).exercises
                    }
                    model.listedWorkouts
        }

    else
        model


{-| Not while a clock runs, which saves a result at every round, nor behind it, where every key of your score does.
-}
refreshEarlier : Model -> Model
refreshEarlier ({ results, available, clock } as model) =
    if isOnClock model || (clock |> Maybe.map Clock.needsTicks |> Maybe.withDefault False) then
        model

    else
        let
            { collection } =
                available
        in
        { model
            | earlier =
                Remembered.refresh (\_ -> EarlierResults.from (Collection.known collection).exercises (Maybe.withDefault Results.none results))
                    { results = results, exercises = collection.exercises, retired = collection.retired.exercises }
                    model.earlier
        }


hideBarsBehindClock : { before : Model } -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
hideBarsBehindClock { before } ( model, cmd ) =
    if isOnClock before == isOnClock model then
        ( model, cmd )

    else
        ( model, Cmd.batch [ Phone.hideBars (isOnClock model), cmd ] )


isOnClock : Model -> Bool
isOnClock { navigation } =
    Navigation.screen navigation == Route.Clock


showDay : Date -> Model -> ( Model, Cmd Msg )
showDay date model =
    startDay date
        (if model.date == Just date then
            model

         else
            { model | date = Just date, today = Today.init }
        )
        |> recordToday


goAhead : Model -> ( Model, Cmd Msg )
goAhead model =
    let
        ahead : Ahead
        ahead =
            model.ahead
                |> Maybe.withDefault { days = 0, before = { choices = model.choices, history = model.history, results = model.results, today = model.today } }
    in
    showDayAfter 1 { model | ahead = Just { ahead | days = ahead.days + 1 } }


comeBackToToday : Model -> ( Model, Cmd Msg )
comeBackToToday model =
    case model.ahead of
        Just { days, before } ->
            { model
                | ahead = Nothing
                , choices = before.choices
                , history = before.history
                , results = before.results
                , today = before.today
                , date = Maybe.map (Date.add Date.Days -days) model.date
            }
                |> showDayAfter 0

        Nothing ->
            ( model, Cmd.none )


showDayAfter : Int -> Model -> ( Model, Cmd Msg )
showDayAfter days model =
    case model.date of
        Just date ->
            showDay (Date.add Date.Days days date) model

        Nothing ->
            ( model, Cmd.none )


toSaveUnlessAhead : (Storage.Unsaved -> Storage.Unsaved) -> Model -> Model
toSaveUnlessAhead save model =
    if model.ahead == Nothing then
        toSave save model

    else
        model


{-| Not during the introduction: a workout that you did not see would count as shown.
-}
startDay : Date -> Model -> ( Model, Cmd Msg )
startDay date model =
    if Navigation.isIntroducing model.navigation || (model.choices |> Maybe.map (Choices.isFor date) |> Maybe.withDefault False) then
        ( model, Cmd.none )

    else
        let
            choices : Choices
            choices =
                Choices.forDay date model.available.collection
        in
        ( { model | choices = Just choices } |> toSaveUnlessAhead (Storage.saveChoices choices), Cmd.none )


changeChoices : (Choices -> Choices) -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
changeChoices change ( model, cmd ) =
    case Maybe.map change model.choices of
        Just choices ->
            if model.choices == Just choices then
                ( model, cmd )

            else
                ( { model | choices = Just choices } |> toSaveUnlessAhead (Storage.saveChoices choices), cmd )

        Nothing ->
            ( model, cmd )


recordToday : ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
recordToday ( model, cmd ) =
    let
        refreshed : Model
        refreshed =
            { model
                | recommendations =
                    WorkoutOfTheDay.refresh
                        { date = model.date
                        , choices = model.choices
                        , collection = model.available.collection
                        , results = model.results
                        , history = model.history
                        , filter = Filter.evenWhenOff model.filterSheet.setting
                        , favourites = Favourites.withChosen (Preference.favourites model.preferences) model.filterSheet.favourites
                        , avoided = Preference.avoided model.preferences
                        }
                        model.recommendations
            }
    in
    ( refreshed, cmd )
        |> record History.recommend refreshed.date (recommendedToday refreshed)


{-| A workout belongs to the day that you started it, also when you train past midnight.
-}
recordFinished : Maybe Clock -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
recordFinished before (( model, _ ) as updated) =
    if Maybe.andThen Clock.finishedWorkout before == Nothing then
        updated |> record History.finish model.clockDate (Maybe.andThen Clock.finishedWorkout model.clock)

    else
        updated


record : (Date -> Workout -> History -> History) -> Maybe Date -> Maybe Workout -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
record change date workout ( model, cmd ) =
    case Maybe.map3 change date workout model.history of
        Just history ->
            if model.history == Just history then
                ( model, cmd )

            else
                ( { model | history = Just history } |> toSaveUnlessAhead (Storage.saveHistory history), cmd )

        Nothing ->
            ( model, cmd )


saveResult : Clock -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
saveResult clock ( model, cmd ) =
    case Maybe.map3 Results.save model.clockDate (Clock.doneBlock clock) model.results of
        Just results ->
            ( { model | results = Just results } |> toSaveUnlessAhead (Storage.saveResults results), cmd )

        Nothing ->
            ( model, cmd )


andThen : (Model -> ( Model, Cmd Msg )) -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
andThen next ( model, cmd ) =
    next model |> Tuple.mapSecond (\nextCmd -> Cmd.batch [ cmd, nextCmd ])


go : (Navigation -> Navigation.Going) -> Model -> ( Model, Cmd Msg )
go to model =
    let
        ( navigation, steps ) =
            to model.navigation
    in
    ( { model | navigation = navigation }, Cmd.batch (List.map (perform model.key) steps) )


perform : Nav.Key -> Navigation.Step -> Cmd Msg
perform key step =
    case step of
        Navigation.PushUrl address ->
            Nav.pushUrl key (Address.toHref address)

        Navigation.ReplaceUrl address ->
            Nav.replaceUrl key (Address.toHref address)

        Navigation.Back steps ->
            Nav.back key steps

        Navigation.ScrollTo pane y ->
            Dom.setViewportOf (Frame.paneId pane) 0 y |> Task.attempt (\_ -> ScrolledTo pane y)

        Navigation.FocusSidePanel ->
            Dom.focus Frame.sidePanelId |> Task.attempt (\_ -> Focused)

        Navigation.FocusIntroduction ->
            Dom.focus Screen.stepTitleId |> Task.attempt (\_ -> Focused)


changeAddress : Address -> Model -> ( Model, Cmd Msg )
changeAddress address model =
    if Navigation.isLeaving { next = address } model.navigation then
        { model | toasts = Toast.close model.toasts }
            |> mergeTwinOnClosing { next = address }
            |> andThen (arrive address)

    else
        arrive address model


{-| A clock that you stopped stays until its address is gone, because Nav.back first reports the address it is leaving.
-}
arrive : Address -> Model -> ( Model, Cmd Msg )
arrive address model =
    go (Navigation.arrive { hasClock = shownClock model /= Nothing, isGone = Available.isGone model.available } address)
        { model
            | askingToDelete = Nothing
            , stoppedClock =
                if address.screen == Route.Clock then
                    model.stoppedClock

                else
                    Nothing
        }
        |> (if Navigation.isIntroducing model.navigation then
                andThen (showDayAfter 0)

            else
                identity
           )


{-| Another filter, or another favourite, starts from the day's own workout again.
-}
updateFilter : FilterSheet.Msg -> Model -> ( Model, Cmd Msg )
updateFilter msg model =
    let
        ( filterSheet, effect ) =
            FilterSheet.update msg model.filterSheet
    in
    (if filterSheet.setting == model.filterSheet.setting && filterSheet.favourites == model.filterSheet.favourites then
        performFilter effect { model | filterSheet = filterSheet }

     else
        performFilter effect { model | filterSheet = filterSheet, toasts = Toast.close model.toasts }
            |> startTodayAgain
    )
        |> recordToday


startTodayAgain : ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
startTodayAgain ( model, cmd ) =
    ( { model | today = Today.init }, cmd ) |> changeChoices Choices.forgetChanged


startClock : Clock -> Model -> ( Model, Cmd Msg )
startClock clock model =
    if model.clock |> Maybe.map Clock.wouldLoseSomething |> Maybe.withDefault False then
        go (Navigation.openSheet Address.ClockQuestion (Address.front (Navigation.address model.navigation))) { model | nextClock = Just clock }

    else
        runClock Navigation.openClock clock model


runClock : (Navigation -> Navigation.Going) -> Clock -> Model -> ( Model, Cmd Msg )
runClock open clock model =
    ( model, Cmd.none )
        |> (model.clock |> Maybe.map saveResult |> Maybe.withDefault identity)
        |> andThen (\saved -> go open { saved | clock = Just clock, clockDate = saved.date })


togglePreference : Choosable -> Preference -> Model -> ( Model, Cmd Msg )
togglePreference ({ subject, name } as choosable) preference model =
    let
        explain : Model -> ( Model, Cmd Msg )
        explain changed =
            if Preference.chosenFor subject changed.preferences == Just preference then
                explainOnce (Explanation.forSubject subject) { name = name, whyNeverAvoid = Preference.whyNeverAvoid subject } changed

            else
                ( changed, Cmd.none )
    in
    unlessExplaining model <|
        case Preference.whyNotChoose preference subject model.preferences of
            Just reason ->
                ( showToast reason Nothing model, Cmd.none )

            Nothing ->
                changePreference choosable preference model |> andThen explain


changePreference : Choosable -> Preference -> Model -> ( Model, Cmd Msg )
changePreference { subject } preference model =
    let
        preferences : Preferences
        preferences =
            Preference.toggle subject preference model.preferences

        keepToday : Date -> Workout -> Maybe Workout
        keepToday date shown =
            if isDoneToday model shown then
                Just shown

            else
                WorkoutOfTheDay.keepToday { before = Preference.avoided model.preferences, after = Preference.avoided preferences } date model.recommendations shown
    in
    ( withPreferences preferences { model | toasts = Toast.close model.toasts }, Cmd.none )
        |> (case Maybe.map2 keepToday model.date (recommendedToday model) of
                Just (Just kept) ->
                    changeChoices (Choices.showChanged { workout = kept.id })

                Just Nothing ->
                    startTodayAgain

                Nothing ->
                    identity
           )
        |> recordToday


{-| An icon alone does not say what it does to the workout of the day. The introduction says it in its own words.
-}
explainOnce : Explanation -> Explanation.Pressed -> Model -> ( Model, Cmd Msg )
explainOnce explanation pressed model =
    if Explanation.isSeen explanation model.explained || Navigation.isIntroducing model.navigation then
        ( model, Cmd.none )

    else
        let
            explained : Explanation.Seen
            explained =
                Explanation.see explanation model.explained
        in
        { model | explained = explained, pressedFirst = Just pressed }
            |> toSave (Storage.saveExplained explained)
            |> go (Navigation.explain explanation)


{-| The second tap of an accidental double tap lands on the same star, under what explains the first.
-}
unlessExplaining : Model -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
unlessExplaining model changed =
    if isExplaining model then
        ( model, Cmd.none )

    else
        changed


isExplaining : Model -> Bool
isExplaining { navigation } =
    (Navigation.address navigation).explanation /= Nothing


togglePreferenceInList : WhenTakenBack -> Choosable -> Preference -> Model -> ( Model, Cmd Msg )
togglePreferenceInList whenTakenBack =
    case whenTakenBack of
        Stays ->
            togglePreference

        Leaves ->
            takeBackPreference


{-| On a slow phone, the second tap of two can still be on the row that leaves.
-}
takeBackPreference : Choosable -> Preference -> Model -> ( Model, Cmd Msg )
takeBackPreference ({ subject, name } as choosable) preference before =
    if Preference.chosenFor subject before.preferences == Just preference && not (isExplaining before) then
        togglePreference choosable preference before
            |> Tuple.mapFirst
                (showToast (PreferenceView.sayTakenBack name preference)
                    (Just (UndoPreference { preferences = before.preferences, choices = before.choices, today = before.today }))
                )

    else
        ( before, Cmd.none )


withPreferences : Preferences -> Model -> Model
withPreferences preferences model =
    { model | preferences = preferences, available = Available.withStarred preferences model.available, askingToDelete = Nothing }
        |> toSave (Storage.savePreferences preferences)


whyNotDelete : Model -> Route -> Maybe String
whyNotDelete { available, preferences } route =
    Available.choosable available.collection route
        |> Maybe.andThen (\{ subject } -> Preference.whyNotDelete subject preferences)


showToast : String -> Maybe Undo -> Model -> Model
showToast text undo model =
    { model | toasts = Toast.show { text = text, undo = undo } model.toasts }


takeBack : Undo -> Model -> ( Model, Cmd Msg )
takeBack undo model =
    case undo of
        UndoRemoval { ownBefore, back } ->
            unlessClosing model (putInPlace [ back ] ownBefore model |> andThen (stayWith [ back ]))

        UndoPreference { preferences, choices, today } ->
            ( withPreferences preferences { model | today = today }, Cmd.none )
                |> changeChoices (\now -> Maybe.withDefault now choices)
                |> recordToday


performFilter : FilterSheet.Effect -> Model -> ( Model, Cmd Msg )
performFilter effect model =
    case effect of
        FilterSheet.NoEffect ->
            ( model, Cmd.none )

        FilterSheet.OpenSheet ->
            go (Navigation.openSheet Address.FilterSheet (Navigation.address model.navigation).screen) model

        FilterSheet.CloseSheet ->
            go Navigation.closeWhatIsOpen model

        FilterSheet.Save filter ->
            ( toSave (Storage.saveFilter filter) model, Cmd.none )

        FilterSheet.SaveNewFavourite { name } filter ->
            toSave (Storage.saveFilter filter) model |> explainOnce Explanation.OfEquipment { name = name, whyNeverAvoid = Nothing }


performLibrary : Library.Effect -> Model -> ( Model, Cmd Msg )
performLibrary effect model =
    case effect of
        Library.NoEffect ->
            ( model, Cmd.none )

        Library.OpenFilterSheet ->
            go (Navigation.openSheet Address.FilterSheet (Navigation.address model.navigation).screen) model

        Library.CloseFilterSheet ->
            go Navigation.closeWhatIsOpen model

        Library.TogglePreference whenTakenBack choosable preference ->
            togglePreferenceInList whenTakenBack choosable preference model


performWorkoutList : WorkoutList.Effect -> Model -> ( Model, Cmd Msg )
performWorkoutList effect model =
    case effect of
        WorkoutList.NoEffect ->
            ( model, Cmd.none )

        WorkoutList.OpenOneOf ( first, others ) ->
            ( model, Random.generate WorkoutPicked (Random.uniform first others) )

        WorkoutList.ClearFilter ->
            updateFilter FilterSheet.Cleared model

        WorkoutList.TogglePreference whenTakenBack choosable preference ->
            togglePreferenceInList whenTakenBack choosable preference model


performBlockList : BlockList.Effect -> Model -> ( Model, Cmd Msg )
performBlockList effect model =
    case effect of
        BlockList.NoEffect ->
            ( model, Cmd.none )

        BlockList.TogglePreference whenTakenBack choosable preference ->
            togglePreferenceInList whenTakenBack choosable preference model


changeToday : AddToToday.Msg -> Model -> ( Model, Cmd Msg )
changeToday change =
    case change of
        AddToToday.AddBlock today block ->
            saveBlocks (\_ -> go comeToToday) today (Remix.addBlock block today)

        AddToToday.RemoveBlock today number ->
            removeBlock today number


comeToToday : Navigation -> Navigation.Going
comeToToday navigation =
    if (Navigation.address navigation).screen == Route.Today then
        Navigation.follow Route.Today navigation

    else
        Navigation.goBackTo ((==) (Address.only Route.Today)) { otherwise = Navigation.follow Route.Today } navigation


removeBlock : Workout -> Int -> Model -> ( Model, Cmd Msg )
removeBlock workout number before =
    let
        remember : WorkoutId -> Model -> ( Model, Cmd Msg )
        remember remixed model =
            ( Maybe.map2 (\own { name } -> showToast (name ++ " removed") (Just (UndoRemoval { ownBefore = own, back = { from = remixed, to = workout.id, renumber = numberBefore } })) model)
                before.available.own
                (NonEmpty.toList workout.blocks |> List.drop number |> List.head)
                |> Maybe.withDefault model
            , Cmd.none
            )

        numberBefore : Int -> Maybe Int
        numberBefore left =
            if left < number then
                Just left

            else
                Just (left + 1)
    in
    saveBlocks remember workout (Remix.removeBlock number workout) before


saveBlocks : (WorkoutId -> Model -> ( Model, Cmd Msg )) -> Workout -> Maybe Remix.Edit -> Model -> ( Model, Cmd Msg )
saveBlocks next workout edit model =
    case edit of
        Just edited ->
            unlessClosing model <|
                let
                    ( remixed, saved ) =
                        saveChanges workout edited model |> mergeTwin
                in
                saved |> andThen (stayWith (Replacing.replacements workout edited remixed)) |> andThen (next remixed)

        Nothing ->
            ( model, Cmd.none )


performBriefing : Briefing.Effect -> Model -> ( Model, Cmd Msg )
performBriefing effect model =
    case effect of
        Briefing.NoEffect ->
            ( model, Cmd.none )

        Briefing.OpenSheet workout ->
            -- Today shows a briefing too, also while another workout is open beside it.
            go
                (Navigation.openSheet Address.ChangeSheet
                    (if Address.front (Navigation.address model.navigation) == Route.Workout workout.id then
                        Route.Workout workout.id

                     else
                        (Navigation.address model.navigation).screen
                    )
                )
                model

        Briefing.CloseSheet ->
            go Navigation.closeWhatIsOpen model

        Briefing.SaveChanges workout changes ->
            unlessClosing model <|
                let
                    edit : Remix.Edit
                    edit =
                        Remix.changeExercises changes workout

                    ( remixed, saved ) =
                        saveChanges workout edit model
                in
                saved |> andThen (stayWith (Replacing.replacements workout edit remixed))

        Briefing.RemoveBlock workout number ->
            removeBlock workout number model

        Briefing.ChooseWarmUp ->
            go (Navigation.follow Route.Blocks) { model | blockList = BlockList.showOnly WarmUp }

        Briefing.ReplaceWith workout next ->
            let
                change : List Replacing
                change =
                    Replacing.only { from = workout.id, to = next.id }
            in
            unlessClosing model (replacing change identity model |> andThen (stayWith change))

        Briefing.SaveChangesAndLeaveExercise workout changes ->
            unlessClosing model <|
                let
                    ( remixed, saved ) =
                        saveChanges workout (Remix.changeExercises changes workout) model |> mergeTwin
                in
                saved |> andThen (leaveExercise remixed)

        Briefing.TogglePreference choosable preference ->
            togglePreference choosable preference model

        Briefing.StartClock workout attempts ->
            startClock (Clock.runBlocks workout attempts) model


unlessClosing : Model -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
unlessClosing model changed =
    if Navigation.isClosing model.navigation then
        ( model, Cmd.none )

    else
        changed


{-| After a restart, nothing says where you came from.
-}
leaveExercise : WorkoutId -> Model -> ( Model, Cmd Msg )
leaveExercise workout model =
    let
        briefing : Route
        briefing =
            if isTodays workout model then
                Route.Today

            else
                Route.Workout workout
    in
    go
        (Navigation.goBackTo (Address.front >> (\route -> route == Route.Workout workout || route == briefing))
            { otherwise = Navigation.replaceScreen briefing }
        )
        model


saveChanges : Workout -> Remix.Edit -> Model -> ( WorkoutId, ( Model, Cmd Msg ) )
saveChanges workout edit model =
    case model.available.own of
        Just own ->
            Replacing.save { recommendations = WorkoutOfTheDay.recommended model.recommendations, collection = model.available.collection } own edit workout
                |> performReplacing workout.id model

        Nothing ->
            ( workout.id, ( { model | saveProblem = Just OwnCannotBeRead }, Cmd.none ) )


mergeTwin : ( WorkoutId, ( Model, Cmd Msg ) ) -> ( WorkoutId, ( Model, Cmd Msg ) )
mergeTwin ( id, ( model, cmd ) ) =
    case model.available.own of
        Just own ->
            Replacing.mergeTwin model.available.collection own id
                |> performReplacing id model
                |> Tuple.mapSecond (Tuple.mapSecond (\nextCmd -> Cmd.batch [ cmd, nextCmd ]))

        Nothing ->
            ( id, ( model, cmd ) )


performReplacing : WorkoutId -> Model -> Replacing.Outcome -> ( WorkoutId, ( Model, Cmd Msg ) )
performReplacing id model outcome =
    case outcome of
        Replacing.Unchanged ->
            ( id, ( model, Cmd.none ) )

        Replacing.Replaced { own, changes, to } ->
            ( to, putInPlace changes own model )


{-| What is saved comes in between, as today's workout has to be found before and after.
-}
replacing : List Replacing -> (Model -> Model) -> Model -> ( Model, Cmd Msg )
replacing changes save model =
    ( save
        { model
            | navigation = Navigation.rename (Replacing.inRoute changes) model.navigation
            , briefing = List.foldl Briefing.movePicks model.briefing changes
            , toasts = Toast.close model.toasts
        }
    , Cmd.none
    )
        |> (case List.filter (\{ from } -> isTodays from model) changes of
                { to } :: _ ->
                    changeChoices (Choices.showChanged { workout = to })

                [] ->
                    identity
           )
        |> recordToday


stayWith : List Replacing -> Model -> ( Model, Cmd Msg )
stayWith changes =
    go (Navigation.stayWith (Replacing.inRoute changes))


recommendedToday : Model -> Maybe Workout
recommendedToday model =
    Today.recommended { recommendations = WorkoutOfTheDay.recommended model.recommendations, changed = changedToday model } model.today


isDoneToday : Model -> Workout -> Bool
isDoneToday { date, history } workout =
    Maybe.map2 (\today days -> History.isDoneOn today days workout) date history |> Maybe.withDefault False


isTodays : WorkoutId -> Model -> Bool
isTodays workout model =
    Maybe.map .id (recommendedToday model) == Just workout


putInPlace : List Replacing -> Own -> Model -> ( Model, Cmd Msg )
putInPlace changes own =
    replacing changes (withSaved own)


{-| When you are done with the changes, and not before: on the way to another remix, yours can be the same as one
that you have.
-}
mergeTwinOnClosing : { next : Address } -> Model -> ( Model, Cmd Msg )
mergeTwinOnClosing { next } model =
    let
        isChanging : Bool
        isChanging =
            List.member (Address.openedSheet (Navigation.address model.navigation)) [ Just Address.ChangeSheet, Just Address.ClockQuestion ]
                && (Address.openedSheet next /= Just Address.ClockQuestion)

        front : Route
        front =
            Address.front (Navigation.address model.navigation)

        changed : Maybe WorkoutId
        changed =
            if front == Route.Today then
                recommendedToday model |> Maybe.map .id

            else
                Route.workoutId front
    in
    case ( isChanging && Address.beside next /= Address.beside (Navigation.address model.navigation), changed ) of
        ( True, Just id ) ->
            mergeTwin ( id, ( model, Cmd.none ) ) |> Tuple.second

        _ ->
            ( model, Cmd.none )


deleteOwn : Route -> Model -> ( Model, Cmd Msg )
deleteOwn route model =
    case Maybe.map2 Tuple.pair model.available.own (Available.deletable model.available.collection route) of
        Just ( before, { remove, list } ) ->
            let
                own : Own
                own =
                    remove before
            in
            withSaved own { model | askingToDelete = Nothing }
                |> go (Navigation.leaveDeleted route { list = list })
                |> recordToday

        Nothing ->
            ( model, Cmd.none )


withSaved : Own -> Model -> Model
withSaved own model =
    { model | available = Available.withOwn own model.available, saveProblem = Nothing, toasts = Toast.close model.toasts }
        |> toSave (Storage.saveOwn own)


performTimer : Timer.Effect -> Model -> ( Model, Cmd Msg )
performTimer effect model =
    case effect of
        Timer.NoEffect ->
            ( model, Cmd.none )

        Timer.StartClock format ->
            startClock (Clock.runTimer format) model


performClock : ClockPage.Effect -> Model -> ( Model, Cmd Msg )
performClock effect model =
    case effect of
        ClockPage.NoEffect ->
            ( model, Cmd.none )

        ClockPage.PlayCue cue ->
            ( model, Sound.play cue )

        ClockPage.ReachCue cue ->
            ( model, Sound.reach cue )

        ClockPage.GoBack ->
            go Navigation.leave model

        ClockPage.Stop ->
            go Navigation.leave { model | clock = Nothing, stoppedClock = model.clock }


shownClock : Model -> Maybe Clock
shownClock { clock, stoppedClock } =
    [ clock, stoppedClock ] |> List.filterMap identity |> List.head


view : Model -> Browser.Document Msg
view model =
    { title = "Coach"
    , body =
        Frame.view
            { onScroll = ScrolledTo
            , onBack = BackPressed
            , onClose = ClosePressed
            , onProfile = ProfilePressed
            , isOnHero = isOnHero
            , clockColours = shownClock model |> Maybe.map ClockPage.colours |> Maybe.withDefault (Attr.class "")
            , viewScreen = viewScreen model
            , viewActions = viewScreenActions model
            , viewSheet = \place -> viewSheet place model
            , explanation = (Navigation.address model.navigation).explanation |> Optional.view (ExplanationView.view { onClose = ExplanationClosed, pressed = model.pressedFirst })
            , toast = Toast.view { onUndo = UndoPressed, onEnd = ToastEnded } model.toasts
            , aboveTabs =
                [ viewSaveProblem model.saveProblem
                , model.askingToDelete |> Maybe.andThen (viewDeleteQuestion model.available.collection) |> Maybe.withDefault (Html.text "")
                , Banner.view { onClose = NoticeClosed, onUpdate = UpdateAccepted } (noticeToShow model)
                , model.clock |> Optional.view (ClockPage.viewBar >> Html.map ClockMsg)
                ]
            }
            model.navigation
    }


{-| A restart would lose a clock. The introduction comes before any notice.
-}
noticeToShow : Model -> Maybe Notice
noticeToShow model =
    if Navigation.isIntroducing model.navigation || (model.notice == Just WaitsForRestart && model.clock /= Nothing) then
        Nothing

    else
        model.notice


viewSheet : Sheet.Place -> Model -> Html Msg
viewSheet place model =
    (case Address.beside (Navigation.address model.navigation) of
        Just (SheetOfScreen sheet) ->
            viewSheetOf sheet (Navigation.address model.navigation).screen place model

        Just (SheetOfPage route sheet) ->
            viewSheetOf sheet route place model

        Just (Page _) ->
            Nothing

        Nothing ->
            Nothing
    )
        |> Maybe.withDefault (Html.text "")


{-| Today and the list of workouts share one filter.
-}
viewSheetOf : Address.Sheet -> Route -> Sheet.Place -> Model -> Maybe (Html Msg)
viewSheetOf sheet route place model =
    let
        viewChanges : Workout -> Html Msg
        viewChanges workout =
            Briefing.viewSheet place model.available.links model.available.collection.exercises workout model.briefing |> Html.map BriefingMsg
    in
    case ( sheet, route ) of
        ( Address.FilterSheet, Route.Today ) ->
            FilterSheet.viewSheet place
                model.available.links
                { goesBy = Filter.evenWhenOff >> Just
                , equipment = model.available.collection.equipment
                , found = List.length (Distinct.byId (WorkoutOfTheDay.recommended model.recommendations))
                , show =
                    \count ->
                        if count == 1 then
                            "Show " ++ Workout.countName count

                        else
                            "Show one of " ++ Workout.countName count
                }
                model.filterSheet
                |> Html.map FilterMsg
                |> Just

        ( Address.FilterSheet, Route.Workouts ) ->
            FilterSheet.viewSheet place
                model.available.links
                { goesBy = Filter.whenOn
                , equipment = model.available.collection.equipment
                , found = List.length (WorkoutList.found model.preferences (Remembered.value model.listedWorkouts) model.workoutList)
                , show = \count -> "Show " ++ Workout.countName count
                }
                model.filterSheet
                |> Html.map FilterMsg
                |> Just

        ( Address.FilterSheet, Route.Library ) ->
            Library.viewFilterSheet place model.available.links model.available.entries model.preferences model.library
                |> Html.map LibraryMsg
                |> Just

        ( Address.ChangeSheet, Route.Today ) ->
            recommendedToday model |> Maybe.map viewChanges

        ( Address.ChangeSheet, Route.Workout id ) ->
            Collection.findWorkout id model.available.collection |> Maybe.map viewChanges

        ( Address.ClockQuestion, _ ) ->
            Maybe.map2 (\next -> ClockPage.viewQuestion place { onGoBack = BackToClockPressed, onStartNew = NextClockPressed next, onClose = ClosePressed })
                model.nextClock
                model.clock

        _ ->
            Nothing


isFilterOpen : Model -> Bool
isFilterOpen { navigation } =
    Address.beside (Navigation.address navigation) == Just (SheetOfScreen Address.FilterSheet)


viewScreenActions : Model -> Route -> List (Html Msg)
viewScreenActions ({ available } as model) route =
    Optional.unless (Available.deletable available.collection route == Nothing)
        ((if whyNotDelete model route == Nothing then
            Button.icon

          else
            Button.unavailable
         )
            { label = "Delete", icon = Icon.delete, onPress = DeletePressed route }
        )
        :: Optional.when (route == Route.Profile)
            (Link.icon { label = "Settings", icon = Icon.gear, href = Route.toHref Route.Settings })
        :: Optional.when (Route.isIntroduction route)
            (Button.icon { label = "Close", icon = Html.span [ Attr.class "text-icon" ] [ Icon.close ], onPress = IntroductionClosed })
        :: (Available.choosable available.collection route
                |> Maybe.map
                    (\{ subject, name } -> PreferenceView.viewInCorner (choosing model) subject name)
                |> Maybe.withDefault []
           )


isOnHero : Route -> Bool
isOnHero route =
    route == Route.Wiki || List.any (\{ id } -> route == Route.Article id) Wiki.Library.all


viewScreen : Model -> Route -> Html Msg
viewScreen model route =
    case route of
        Route.Today ->
            model.date
                |> Maybe.map
                    (\date ->
                        Today.view model.available.links
                            date
                            { recommendations = WorkoutOfTheDay.recommended model.recommendations
                            , changed = changedToday model
                            , filter = Filter.evenWhenOff model.filterSheet.setting
                            , possible = possibleNow model
                            , avoided = avoidedByKind model
                            , viewPreference = WorkoutView.viewPreference (choosing model)
                            , history = Maybe.withDefault History.none model.history
                            , earlier = Remembered.value model.earlier
                            , collection = model.available.collection
                            , viewBriefing =
                                \workout ->
                                    Briefing.viewBriefing model.available.links Html.h3 { exercises = model.available.collection.exercises, preferences = model.preferences, today = model.date, earlier = Remembered.value model.earlier } (todaysChanges model workout) workout model.briefing
                                        |> Html.map BriefingMsg
                            , viewStart = \workout -> Briefing.viewStart workout model.briefing |> Html.map BriefingMsg
                            , viewFilters =
                                \{ isOnlyAction } ->
                                    FilterSheet.viewButton { isOpen = isFilterOpen model, isOnlyAction = isOnlyAction } model.filterSheet |> Html.map FilterMsg
                            , toMsg = TodayMsg
                            }
                            model.today
                    )
                |> Maybe.withDefault (Html.text "")

        Route.Workouts ->
            WorkoutList.view model.available.links
                { equipment = model.available.collection.equipment
                , filter = Filter.whenOn model.filterSheet.setting
                , workouts = Remembered.value model.listedWorkouts
                , preferences = model.preferences
                , viewFilters = FilterSheet.viewButtonInRow { isOpen = isFilterOpen model } model.available.collection.equipment model.filterSheet |> Html.map FilterMsg
                , toMsg = WorkoutListMsg
                }
                model.workoutList

        Route.Workout id ->
            Collection.findWorkout id model.available.collection
                |> Maybe.map
                    (\workout ->
                        Briefing.view model.available.links { exercises = model.available.collection.exercises, preferences = model.preferences, today = model.date, earlier = Remembered.value model.earlier, possible = possibleNow model } (todaysChanges model workout) workout model.briefing
                            |> Html.map BriefingMsg
                    )
                |> Maybe.withDefault viewNotFound

        Route.WorkoutExercise { workout, blockNumber, exercise } ->
            Collection.findExercise exercise model.available.collection
                |> Maybe.map
                    (viewExercise model
                        (Collection.findWorkout workout model.available.collection
                            |> Maybe.andThen (\found -> Briefing.inBlock BriefingMsg model.available.collection.exercises blockNumber found model.briefing)
                        )
                    )
                |> Maybe.withDefault viewNotFound

        Route.Blocks ->
            BlockList.view model.available.links { today = recommendedToday model, blocks = model.available.collection.blocks, preferences = model.preferences } model.blockList |> Html.map BlockListMsg

        Route.Block id ->
            Collection.findBlock id model.available.collection
                |> Maybe.map (viewBlock model)
                |> Maybe.withDefault viewNotFound

        Route.Library ->
            Library.view model.available.links { entries = model.available.entries, preferences = model.preferences, isFilterOpen = isFilterOpen model } model.library |> Html.map LibraryMsg

        Route.Exercise id ->
            Collection.findExercise id model.available.collection
                |> Maybe.map (viewExercise model Nothing)
                |> Maybe.withDefault viewNotFound

        Route.Timer ->
            Timer.view model.available.links model.timer |> Html.map TimerMsg

        Route.Wiki ->
            Wiki.viewIntroduction model.available.wiki

        Route.Article id ->
            Wiki.Library.find id
                |> Maybe.map (Wiki.viewArticle model.available.wiki model.wiki >> Html.map WikiMsg)
                |> Maybe.withDefault viewNotFound

        Route.Clock ->
            shownClock model
                |> Optional.view (ClockPage.view model.available.links >> Html.map ClockMsg)

        Route.Profile ->
            model.date
                |> Optional.view
                    (\date ->
                        Profile.view model.available.links
                            { date = date
                            , collection = model.available.collection
                            , results = Maybe.withDefault Results.none model.results
                            , equipment = Filter.chosenEquipment model.available.collection.equipment (Filter.evenWhenOff model.filterSheet.setting)
                            , preferences = model.preferences
                            , onShowExercises = ExercisesPressed
                            }
                    )

        Route.Settings ->
            Settings.view model.available.links
                { onChooseLook = LookChosen
                , onNextDay = NextDayPressed
                , onBackToToday = BackToTodayPressed
                , onLeavePreview = PreviewLeft
                , onOpenPreview = PreviewOpened
                , onForgetPreview = PreviewForgotten
                }
                { date = model.date
                , isAhead = model.ahead /= Nothing
                , hasClock = model.clock /= Nothing
                , workoutOfTheDay = recommendedToday model
                }
                model.look
                model.running

        Route.Introduction step ->
            Introduction.view
                { filterSheet = model.filterSheet
                , onFilter = FilterMsg
                , equipment = model.available.collection.equipment
                , entries = model.available.entries
                , preferences = model.preferences
                , exerciseList = model.introducedExercises
                , onExerciseList = IntroducedExercisesMsg
                , onTogglePreference = PreferenceToggledInList
                , onDone = IntroductionStepDone
                }
                step

        Route.Equipment ->
            Profile.viewEquipment model.available.links
                (FilterSheet.viewEquipment model.available.links model.available.collection.equipment model.filterSheet |> Html.map FilterMsg)


viewExercise : Model -> Maybe (Exercises.InWorkout Msg) -> Exercise -> Html Msg
viewExercise ({ available } as model) inWorkout exercise =
    Exercises.view available.links (choosing model) inWorkout available.collection exercise


choosing : Model -> Choosing Msg
choosing { preferences } =
    { preferences = preferences, onToggle = PreferenceToggled }


possibleNow : Model -> Possible
possibleNow { filterSheet, preferences } =
    { equipment = (Filter.evenWhenOff filterSheet.setting).equipment, avoided = (Preference.avoided preferences).exercises }


{-| Something of your own that you avoid can be gone.
-}
avoidedByKind : Model -> List (Today.Avoided Msg)
avoidedByKind { preferences, available } =
    let
        { exercises, blocks, workouts } =
            Preference.avoided preferences

        namesOf : (Id what -> Collection -> Maybe { a | name : String }) -> List (Id what) -> List String
        namesOf find =
            List.filterMap (\id -> find id available.collection) >> List.map .name
    in
    [ { kind = "Exercises", names = namesOf Collection.findExercise exercises, onShow = ExercisesPressed (Chosen Avoided) }
    , { kind = "Blocks", names = namesOf Collection.findBlock blocks, onShow = AvoidedBlocksPressed }
    , { kind = "Workouts", names = namesOf Collection.findWorkout workouts, onShow = AvoidedWorkoutsPressed }
    ]
        |> List.filter (.names >> List.isEmpty >> not)


todaysChanges : Model -> Workout -> Briefing.TodaysChanges
todaysChanges model workout =
    { withAnotherWarmUp =
        if isTodays workout.id model then
            WarmedUp.withAnother (\id -> Collection.findWorkout id model.available.collection)
                (WorkoutOfTheDay.shelf model.recommendations)
                workout

        else
            Nothing
    , missesWarmUp =
        isTodays workout.id model
            && not (WarmedUp.hasWarmUp workout)
            && (changedToday model /= Nothing || not (Filter.allows (Filter.evenWhenOff model.filterSheet.setting) WarmUp))
    }


changedToday : Model -> Maybe Workout
changedToday { choices, available } =
    choices |> Maybe.andThen Choices.changed |> Maybe.andThen (\id -> Collection.findWorkout id available.collection)


viewBlock : Model -> Block -> Html Msg
viewBlock ({ available } as model) block =
    Blocks.viewBlock available.links
        { today = recommendedToday model
        , paired = List.filter (Block.arePaired block) available.collection.blocks
        , workouts = Collection.blockUsers block.id available.collection
        , choosing = choosing model
        , date = model.date
        , earlier = EarlierResults.ofBlock block.id (Remembered.value model.earlier)
        , toMsg = AddToTodayMsg
        }
        block


viewDeleteQuestion : Collection -> Route -> Maybe (Html Msg)
viewDeleteQuestion collection route =
    Available.deletable collection route
        |> Maybe.map
            (\{ name, usedBy } ->
                Html.div [ Attr.class "flex flex-col gap-3 material-floating rounded-floating p-4" ]
                    (DeleteQuestion.view { name = name, usedBy = usedBy, onConfirm = DeleteConfirmed route, onCancel = DeleteCancelled })
            )


viewSaveProblem : Maybe SaveProblem -> Html Msg
viewSaveProblem saveProblem =
    case saveProblem of
        Just problem ->
            Html.div [ Attr.class "flex items-center justify-between gap-4 material-floating rounded-floating px-4", Attr.attribute "role" "alert" ]
                [ Html.text (describeSaveProblem problem)
                , Button.close { label = "Close", onPress = SaveFailureClosed }
                ]

        Nothing ->
            Html.text ""


describeSaveProblem : SaveProblem -> String
describeSaveProblem problem =
    case problem of
        PhoneCannotSave ->
            "Your phone could not save this. Is it full?"

        ResultsCannotBeRead ->
            "Your results from before cannot be read. New ones are not saved, so that the old ones are not lost. Start the app again."

        OwnCannotBeRead ->
            "What you saved before cannot be read. Nothing is saved now, so that it is not lost. Start the app again."


viewNotFound : Html msg
viewNotFound =
    Screen.view (Html.text "Not found") [ Screen.message [ Html.text "This is not in the app any more." ] ]
