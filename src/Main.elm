module Main exposing (Closing, Flags, Left, Model, Msg, Panes, SaveProblem, Window, main)

import Address exposing (Address, Beside(..), Move(..))
import Blocks.EditPage as BlockEditor
import Blocks.Page as Blocks
import Browser
import Browser.Dom as Dom
import Browser.Events
import Browser.Navigation as Nav
import Builds.Banner as Banner
import Builds.Notice exposing (Notice(..))
import Builds.Running exposing (Running)
import Builds.Shell as Shell
import Clock.Notification exposing (Notification)
import Clock.Page as Clock
import Clock.Phone as Phone
import Clock.Sound as Sound
import Date exposing (Date)
import Exercises.EditPage as ExerciseEditor
import Exercises.EquipmentLibrary
import Exercises.Exercise as Exercise
import Exercises.Library
import Exercises.Page as Exercises
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Html.Keyed as Keyed
import Json.Decode as Decode exposing (Decoder)
import Json.Encode exposing (Value)
import Library.Collection as Collection exposing (Collection)
import Library.Own as Own exposing (Own)
import Library.Page as Library
import Library.Storage as Storage
import Random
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
import Today.Steering as Steering exposing (Trained)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Screen as Screen
import UI.Sheet as Sheet
import Url exposing (Url)
import Wiki.Contents as Contents exposing (Contents)
import Wiki.Library
import Wiki.Links exposing (Links)
import Wiki.Page as Wiki
import Workouts.Block as Block exposing (Block)
import Workouts.Composer as Composer
import Workouts.EditPage as WorkoutEditor
import Workouts.Favourites as Favourites
import Workouts.Filter as Filter
import Workouts.FilterSheet as FilterSheet
import Workouts.Library
import Workouts.ListPage as WorkoutList
import Workouts.Page as Briefing
import Workouts.Remix as Remix
import Workouts.Results as Results exposing (Results)
import Workouts.Workout as Workout exposing (Workout)


type alias Model =
    { key : Nav.Key
    , startedAt : Route
    , address : Address
    , window : Window
    , scrolledTo : Panes Float
    , leftAt : List Left
    , isLeavingEditor : Bool
    , closing : Closing
    , downloaded : Collection
    , own : Maybe Own
    , collection : Collection
    , links : Links Route
    , workoutEditor : Maybe ( Route, WorkoutEditor.Model )
    , blockEditor : Maybe ( Route, BlockEditor.Model )
    , exerciseEditor : Maybe ( Route, ExerciseEditor.Model )
    , saveProblem : Maybe SaveProblem
    , date : Maybe Date
    , choices : Maybe Choices
    , history : Maybe History
    , results : Maybe Results
    , today : Today.Model
    , filterSheet : FilterSheet.Model
    , workoutList : WorkoutList.Model
    , briefing : Briefing.Model
    , timer : Timer.Model
    , library : Library.Model
    , clock : Maybe Clock.Model
    , stoppedClock : Maybe Clock.Model
    , onPhone : Maybe Notification
    , notice : Maybe Notice
    , running : Maybe Running
    , look : Look
    }


{-| A page that you left, to go back to. A workout on it can have become a remix since, or its original again.
-}
type alias Left =
    { address : Address, became : Address, scrolledTo : Panes Float }


{-| The address says what is open: a sheet, or a page beside the screen. Closing it goes back in the
history, which takes a moment. Until then it stays, so that a tap does not land on what is under it,
and a second tap does not go back once more.
-}
type Closing
    = NotClosing
    | Closing
    | ClosingToReplaceScreen Route


type alias Flags =
    { look : { appearance : Maybe String, theme : Maybe String, platform : Maybe String }
    , saved : Value
    , window : Window
    }


type alias Window =
    { width : Int, height : Int }


type SaveProblem
    = PhoneCannotSave
    | ResultsCannotBeRead
    | OwnCannotBeRead


type Msg
    = LinkClicked Browser.UrlRequest
    | ScrolledTo Pane Float
    | UrlChanged Url
    | Resized Window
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
    | ClosePressed
    | SettingsPressed
    | SidePanelFocused
    | LibraryDownloaded Value
    | SaveFailed
    | SaveFailureClosed
    | WorkoutEditorMsg WorkoutEditor.Msg
    | BlockEditorMsg BlockEditor.Msg
    | ExerciseEditorMsg ExerciseEditor.Msg


main : Program Flags Model Msg
main =
    Browser.application
        { init = init
        , update = \msg model -> update msg model |> tellPhone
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

        address : Address
        address =
            Address.fromUrl url

        start : Route
        start =
            if isWide flags then
                address.screen

            else
                Address.front address

        ( model, showStart ) =
            show (Address.only start)
                { key = key
                , startedAt = start
                , address = Address.only start
                , window = flags.window
                , scrolledTo = { screen = 0, panel = 0 }
                , leftAt = []
                , isLeavingEditor = False
                , closing = NotClosing
                , downloaded = library
                , own = saved.own
                , collection = withOwn saved.own library
                , links = Contents.links (wiki library)
                , workoutEditor = Nothing
                , blockEditor = Nothing
                , exerciseEditor = Nothing
                , saveProblem =
                    if saved.results == Nothing then
                        Just ResultsCannotBeRead

                    else
                        Nothing
                , date = Nothing
                , choices = saved.choices
                , history = saved.history
                , results = saved.results
                , today = Today.init
                , filterSheet = FilterSheet.init saved.filter
                , workoutList = WorkoutList.init
                , briefing = Briefing.init
                , timer = Timer.init
                , library = Library.init
                , clock = Nothing
                , stoppedClock = Nothing
                , onPhone = Nothing
                , notice = Nothing
                , running = Nothing
                , look = Look.fromIds flags.look
                }
    in
    ( model
    , Cmd.batch
        [ if address.opened == Nothing then
            showStart

          else
            -- As after a reload. There may be nothing to go back to when it closes, so it does not open.
            Nav.replaceUrl key (Route.toHref start)
        , readDate
        ]
    )


withOwn : Maybe Own -> Collection -> Collection
withOwn own library =
    own
        |> Maybe.map (\found -> Collection.withOwn (Own.read (Collection.known library) found) library)
        |> Maybe.withDefault library


{-| Room for the rail and two pages. A phone on its side is as wide, but too low.
-}
isWide : { a | window : Window } -> Bool
isWide { window } =
    window.width >= 840 && window.height >= 480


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
        , Phone.pauses (Clock.PausePressedOnPhone >> ClockMsg)
        , Phone.resumes (Clock.ResumePressedOnPhone >> ClockMsg)
        , if model.clock |> Maybe.map Clock.isTicking |> Maybe.withDefault False then
            Time.every 100 (Clock.Ticked >> ClockMsg)

          else
            Sub.none
        ]


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        LinkClicked (Browser.Internal url) ->
            followLink (Route.fromUrl url) model

        LinkClicked (Browser.External href) ->
            ( model, Nav.load href )

        ScrolledTo pane y ->
            ( { model | scrolledTo = scrolled pane y model.scrolledTo }, Cmd.none )

        UrlChanged url ->
            changeAddress (Address.fromUrl url) model

        Resized window ->
            -- Android's keyboard only takes height. The field you type in must not move to another layout.
            ( if window.width == model.window.width && window.height < model.window.height then
                model

              else
                { model | window = window }
            , Cmd.none
            )

        DateMayHaveChanged ->
            ( model, readDate )

        DateRead date ->
            startDay date
                (if model.date == Just date then
                    model

                 else
                    { model | date = Just date, today = Today.init }
                )
                |> recordToday

        FilterMsg filterMsg ->
            updateFilter filterMsg model

        WorkoutListMsg listMsg ->
            let
                ( workoutList, effect ) =
                    WorkoutList.update listMsg model.workoutList
            in
            performWorkoutList effect { model | workoutList = workoutList }

        WorkoutPicked workout ->
            followLink (Route.Workout workout.id) model

        BriefingMsg briefingMsg ->
            let
                ( briefing, effect ) =
                    Briefing.update briefingMsg model.briefing
            in
            performBriefing effect { model | briefing = briefing }

        TodayMsg todayMsg ->
            ( { model | today = Today.update todayMsg model.today }, Cmd.none )
                |> changeChoices Choices.forgetChanged
                |> recordToday

        TimerMsg timerMsg ->
            let
                ( timer, effect ) =
                    Timer.update timerMsg model.timer
            in
            performTimer effect { model | timer = timer }

        LibraryMsg libraryMsg ->
            ( { model | library = Library.update libraryMsg model.library }, Cmd.none )

        ClockMsg clockMsg ->
            case model.clock |> Maybe.map (\before -> ( before, Clock.update clockMsg before )) of
                Just ( before, ( clock, effect ) ) ->
                    performClock effect { model | clock = Just clock }
                        |> recordFinished model.clock
                        |> (if effect == Clock.Stop || Clock.hasMoreToSave { before = before } clock then
                                saveResult clock

                            else
                                identity
                           )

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

        ClosePressed ->
            closeWhatIsOpen model

        SidePanelFocused ->
            ( model, Cmd.none )

        SettingsPressed ->
            followLink Route.Settings model

        LibraryDownloaded download ->
            case Storage.readDownload Exercises.EquipmentLibrary.all download of
                Just library ->
                    ( { model | downloaded = library, links = Contents.links (wiki library) } |> withCollection (withOwn model.own library)
                    , Storage.saveLibrary download
                    )
                        |> recordToday

                Nothing ->
                    ( model, Cmd.none )

        SaveFailed ->
            ( { model | saveProblem = Just PhoneCannotSave }, Cmd.none )

        SaveFailureClosed ->
            ( { model | saveProblem = Nothing }, Cmd.none )

        WorkoutEditorMsg editorMsg ->
            case model.workoutEditor of
                Just ( route, editor ) ->
                    let
                        ( changed, effect ) =
                            WorkoutEditor.update editorMsg editor
                    in
                    performWorkoutEditor effect { model | workoutEditor = Just ( route, changed ) }

                Nothing ->
                    ( model, Cmd.none )

        BlockEditorMsg editorMsg ->
            case model.blockEditor of
                Just ( route, editor ) ->
                    let
                        ( changed, effect ) =
                            BlockEditor.update editorMsg editor
                    in
                    performBlockEditor effect { model | blockEditor = Just ( route, changed ) }

                Nothing ->
                    ( model, Cmd.none )

        ExerciseEditorMsg editorMsg ->
            case model.exerciseEditor of
                Just ( route, editor ) ->
                    let
                        ( changed, effect ) =
                            ExerciseEditor.update editorMsg editor
                    in
                    performExerciseEditor effect { model | exerciseEditor = Just ( route, changed ) }

                Nothing ->
                    ( model, Cmd.none )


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


startDay : Date -> Model -> ( Model, Cmd Msg )
startDay date model =
    if model.choices |> Maybe.map (Choices.isFor date) |> Maybe.withDefault False then
        ( model, Cmd.none )

    else
        let
            choices : Choices
            choices =
                Choices.forDay date model.collection
        in
        ( { model | choices = Just choices }, Storage.saveChoices choices )


changeChoices : (Choices -> Choices) -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
changeChoices change ( model, cmd ) =
    case Maybe.map change model.choices of
        Just choices ->
            if model.choices == Just choices then
                ( model, cmd )

            else
                ( { model | choices = Just choices }, Cmd.batch [ cmd, Storage.saveChoices choices ] )

        Nothing ->
            ( model, cmd )


recordToday : ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
recordToday (( model, _ ) as updated) =
    updated
        |> record History.recommend (recommendedToday model)


{-| Only at the moment it ends: the clock can stay open until the next day.
-}
recordFinished : Maybe Clock.Model -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
recordFinished before (( model, _ ) as updated) =
    if Maybe.andThen Clock.finishedWorkout before == Nothing then
        updated |> record History.finish (Maybe.andThen Clock.finishedWorkout model.clock)

    else
        updated


record : (Date -> Workout -> History -> History) -> Maybe Workout -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
record change workout ( model, cmd ) =
    case Maybe.map3 change model.date workout model.history of
        Just history ->
            if model.history == Just history then
                ( model, cmd )

            else
                ( { model | history = Just history }, Cmd.batch [ cmd, Storage.saveHistory history ] )

        Nothing ->
            ( model, cmd )


saveResult : Clock.Model -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
saveResult clock ( model, cmd ) =
    case Maybe.map3 Results.save model.date (Clock.doneBlock clock) model.results of
        Just results ->
            ( { model | results = Just results }, Cmd.batch [ cmd, Storage.saveResults results ] )

        Nothing ->
            ( model, cmd )


{-| Going back can lead to something of your own that you deleted. Then it goes back once more.
-}
changeAddress : Address -> Model -> ( Model, Cmd Msg )
changeAddress address model =
    if address == model.address then
        -- Nav.back first reports the address it is leaving.
        show address model

    else
        case model.closing of
            ClosingToReplaceScreen next ->
                ( { model | address = address, closing = NotClosing, leftAt = List.drop 1 model.leftAt }, Nav.replaceUrl model.key (Route.toHref next) )

            _ ->
                let
                    ( merged, mergeCmd ) =
                        mergeTwinOnClosing { next = address } { model | closing = NotClosing }
                in
                case merged.leftAt of
                    left :: others ->
                        -- Whatever is pushed puts the address it leaves on top, so only going back finds its own there.
                        if left.address == address && left.became /= address then
                            { merged | leftAt = { left | address = left.became } :: others }
                                |> arriveAt left.became
                                |> Tuple.mapSecond (\cmd -> Cmd.batch [ mergeCmd, cmd, Nav.replaceUrl model.key (Address.toHref left.became) ])

                        else
                            arriveAt address merged |> Tuple.mapSecond (\cmd -> Cmd.batch [ mergeCmd, cmd ])

                    [] ->
                        arriveAt address merged |> Tuple.mapSecond (\cmd -> Cmd.batch [ mergeCmd, cmd ])


arriveAt : Address -> Model -> ( Model, Cmd Msg )
arriveAt address model =
    let
        ( shown, cmd ) =
            show address (closeLeftEditor address.screen model)
                |> scrollBackFrom model
    in
    ( shown
    , if isDeleted address.screen shown || isDeleted (Address.front address) shown then
        Nav.back model.key 1

      else if isWide shown && Address.beside address /= Nothing && Address.beside address /= Address.beside model.address then
        Cmd.batch [ cmd, Dom.focus sidePanelId |> Task.attempt (\_ -> SidePanelFocused) ]

      else
        cmd
    )


type Pane
    = ScreenPane
    | PanelPane


type alias Panes a =
    { screen : a, panel : a }


screenOf : Model -> Route
screenOf model =
    if isWide model then
        model.address.screen

    else
        Address.front model.address


pageBeside : Model -> Maybe Route
pageBeside model =
    case ( isWide model, Address.beside model.address ) of
        ( True, Just (Page route) ) ->
            Just route

        _ ->
            Nothing


{-| A pane that still shows the same page stays as it is.
-}
scrollBackFrom : Model -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
scrollBackFrom before ( model, cmd ) =
    let
        ( leftHere, leftAt ) =
            case model.leftAt of
                left :: others ->
                    if left.address == model.address then
                        ( Just left.scrolledTo, others )

                    else
                        ( Nothing, model.leftAt )

                [] ->
                    ( Nothing, [] )

        scroll : Pane -> Bool -> Float -> Maybe Float -> ( Float, Cmd Msg )
        scroll pane isSamePage scrolledTo left =
            case ( isSamePage, left ) of
                ( True, _ ) ->
                    ( scrolledTo, Cmd.none )

                ( False, Just y ) ->
                    ( y, Dom.setViewportOf (paneId pane) 0 y |> Task.attempt (\_ -> ScrolledTo pane y) )

                ( False, Nothing ) ->
                    ( 0, Cmd.none )

        ( screen, scrollScreen ) =
            scroll ScreenPane (screenOf before == screenOf model) model.scrolledTo.screen (Maybe.map .screen leftHere)

        ( panel, scrollPanel ) =
            scroll PanelPane (pageBeside before == pageBeside model) model.scrolledTo.panel (Maybe.map .panel leftHere)
    in
    ( { model | leftAt = leftAt, scrolledTo = { screen = screen, panel = panel } }
    , Cmd.batch [ cmd, scrollScreen, scrollPanel ]
    )


scrolled : Pane -> Float -> Panes Float -> Panes Float
scrolled pane y before =
    case pane of
        ScreenPane ->
            { before | screen = y }

        PanelPane ->
            { before | panel = y }


{-| Silent when nothing moved: a message just before a tap delays what the tap saves.
-}
scrolledFrom : Pane -> Panes Float -> Decoder Msg
scrolledFrom pane before =
    Decode.at [ "currentTarget", "scrollTop" ] Decode.float
        |> Decode.andThen
            (\y ->
                if scrolled pane y before == before then
                    Decode.fail "It did not scroll."

                else
                    Decode.succeed (ScrolledTo pane y)
            )


paneId : Pane -> String
paneId pane =
    case pane of
        ScreenPane ->
            "screen"

        PanelPane ->
            "panel"


closeLeftEditor : Route -> Model -> Model
closeLeftEditor next model =
    let
        close : Maybe ( Route, editor ) -> Maybe ( Route, editor )
        close editor =
            if Maybe.map Tuple.first editor == Just model.address.screen then
                Nothing

            else
                editor
    in
    if model.isLeavingEditor && next /= model.address.screen then
        { model
            | isLeavingEditor = False
            , workoutEditor = close model.workoutEditor
            , blockEditor = close model.blockEditor
            , exerciseEditor = close model.exerciseEditor
        }

    else
        model


isDeleted : Route -> Model -> Bool
isDeleted route { own, collection } =
    let
        isMissing : (String -> Collection -> Maybe a) -> String -> Bool
        isMissing find id =
            own /= Nothing && Own.isOwn id && find id collection == Nothing
    in
    case route of
        Route.Workout id ->
            isMissing Collection.findWorkout id

        Route.WorkoutExercise { workout, exercise } ->
            isMissing Collection.findWorkout workout || isMissing Collection.findExercise exercise

        Route.EditWorkout id ->
            isMissing Collection.findWorkout id

        Route.Block id ->
            isMissing Collection.findBlock id

        Route.EditBlock id ->
            isMissing Collection.findBlock id

        Route.Exercise id ->
            isMissing Collection.findExercise id

        Route.EditExercise id ->
            isMissing Collection.findExercise id

        _ ->
            False


{-| What you typed is still there when you come back from another screen, such as the wiki.
-}
openEditor : Route -> Model -> Model
openEditor route model =
    let
        reopen : (a -> { editor | isAskingToDelete : Bool }) -> Maybe ( Route, { editor | isAskingToDelete : Bool } ) -> Maybe a -> Maybe ( Route, { editor | isAskingToDelete : Bool } )
        reopen toEditor open item =
            if Maybe.map Tuple.first open == Just route then
                open |> Maybe.map (Tuple.mapSecond (\editor -> { editor | isAskingToDelete = False }))

            else
                item |> Maybe.map (\found -> ( route, toEditor found ))
    in
    case route of
        Route.NewWorkout ->
            { model | workoutEditor = Just WorkoutEditor.blank |> reopen identity model.workoutEditor }

        Route.EditWorkout id ->
            { model | workoutEditor = Collection.findWorkout id model.collection |> reopen (\workout -> WorkoutEditor.init { original = originalOf workout model.collection } workout) model.workoutEditor }

        Route.NewBlock ->
            { model | blockEditor = List.head model.collection.exercises |> reopen (BlockEditor.blank >> BlockEditor.init) model.blockEditor }

        Route.EditBlock id ->
            { model | blockEditor = Collection.findBlock id model.collection |> reopen (withAllPairings model.collection >> BlockEditor.init) model.blockEditor }

        Route.NewExercise ->
            { model | exerciseEditor = Just ExerciseEditor.blank |> reopen ExerciseEditor.init model.exerciseEditor }

        Route.EditExercise id ->
            { model | exerciseEditor = Collection.findExercise id model.collection |> reopen ExerciseEditor.init model.exerciseEditor }

        _ ->
            model


{-| What is in the library is its own original, until you change it.
-}
originalOf : Workout -> Collection -> Maybe Workout
originalOf workout collection =
    case workout.remix of
        Just { original } ->
            Collection.findWorkout original.id collection

        Nothing ->
            if Own.isOwn workout.id then
                Nothing

            else
                Just workout


{-| A copy also goes well with the blocks that name the original.
-}
withAllPairings : Collection -> Block -> Block
withAllPairings { blocks } block =
    if Own.isOwn block.id then
        block

    else
        { block | pairings = block.pairings ++ (blocks |> List.filter (\other -> List.member block.id other.pairings && not (List.member other.id block.pairings)) |> List.map .id) }


{-| Another filter, or another favourite, starts from the day's own workout again.
-}
updateFilter : FilterSheet.Msg -> Model -> ( Model, Cmd Msg )
updateFilter msg model =
    let
        ( filterSheet, effect ) =
            FilterSheet.update msg model.filterSheet

        isSame : Bool
        isSame =
            filterSheet.filter == model.filterSheet.filter && filterSheet.favourites == model.filterSheet.favourites
    in
    performFilter effect
        { model
            | filterSheet = filterSheet
            , today =
                if isSame then
                    model.today

                else
                    Today.init
        }
        |> (if isSame then
                identity

            else
                changeChoices Choices.forgetChanged
           )
        |> recordToday


{-| The clock's address means nothing without a clock, as after a reload. One that you
stopped stays until its address is gone, because Nav.back first reports the address it is leaving.
-}
show : Address -> Model -> ( Model, Cmd Msg )
show address before =
    let
        model : Model
        model =
            openEditor address.screen before
    in
    if address.screen /= Route.Clock then
        ( { model | address = address, stoppedClock = Nothing }, Cmd.none )

    else if model.clock == Nothing && model.stoppedClock == Nothing then
        ( { model | address = Address.only Route.Today }, Nav.replaceUrl model.key (Route.toHref Route.Today) )

    else
        ( { model | address = address }, Cmd.none )


startClock : Clock.Model -> Model -> ( Model, Cmd Msg )
startClock clock model =
    move (Push (Address.only Route.Clock)) { model | clock = Just clock }
        |> (model.clock |> Maybe.map saveResult |> Maybe.withDefault identity)


followLink : Route -> Model -> ( Model, Cmd Msg )
followLink route model =
    move (Address.follow { isWide = isWide model } route model.address) model


openSheet : Address.Sheet -> Route -> Model -> ( Model, Cmd Msg )
openSheet sheet route model =
    move (Address.openSheet sheet route model.address) model


closeWhatIsOpen : Model -> ( Model, Cmd Msg )
closeWhatIsOpen model =
    move (Address.close model.address) model


{-| A swipe closes a sheet several times, and must go back only once.
-}
move : Move -> Model -> ( Model, Cmd Msg )
move to model =
    case to of
        Stay ->
            ( model, Cmd.none )

        Push address ->
            ( { model | leftAt = { address = model.address, became = model.address, scrolledTo = model.scrolledTo } :: model.leftAt }, Nav.pushUrl model.key (Address.toHref address) )

        Replace address ->
            ( model, Nav.replaceUrl model.key (Address.toHref address) )

        GoBack steps ->
            if model.closing == NotClosing then
                goBack steps { model | closing = Closing }

            else
                ( model, Cmd.none )


goBack : Int -> Model -> ( Model, Cmd Msg )
goBack steps model =
    ( { model | leftAt = List.drop (steps - 1) model.leftAt }, Nav.back model.key steps )


performFilter : FilterSheet.Effect -> Model -> ( Model, Cmd Msg )
performFilter effect model =
    case effect of
        FilterSheet.NoEffect ->
            ( model, Cmd.none )

        FilterSheet.OpenSheet ->
            openSheet Address.FilterSheet model.address.screen model

        FilterSheet.CloseSheet ->
            closeWhatIsOpen model

        FilterSheet.Save filter ->
            ( model, Storage.saveFilter filter )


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

        Briefing.OpenSheet workout ->
            -- Today shows a briefing too, also while another workout is open beside it.
            openSheet Address.ChangeSheet
                (if Address.front model.address == Route.Workout workout.id then
                    Route.Workout workout.id

                 else
                    model.address.screen
                )
                model

        Briefing.CloseSheet ->
            closeWhatIsOpen model

        Briefing.SaveChanges workout changes ->
            if model.closing == NotClosing then
                let
                    ( remixed, saved, cmd ) =
                        saveChanges workout changes model
                in
                stayWith { from = workout.id, to = remixed } saved |> Tuple.mapSecond (\stay -> Cmd.batch [ cmd, stay ])

            else
                ( model, Cmd.none )

        Briefing.SaveChangesAndLeaveExercise workout changes ->
            if model.closing == NotClosing then
                let
                    ( remixed, saved, cmd ) =
                        saveChanges workout changes model

                    ( id, merged, mergeCmd ) =
                        mergeTwin remixed saved
                in
                leaveExercise id merged |> Tuple.mapSecond (\leave -> Cmd.batch [ cmd, mergeCmd, leave ])

            else
                ( model, Cmd.none )

        Briefing.StartClock workout attempts ->
            startClock (Clock.runBlocks workout attempts) model


leaveExercise : String -> Model -> ( Model, Cmd Msg )
leaveExercise workout model =
    case Address.beside model.address of
        Just (Page (Route.WorkoutExercise _)) ->
            move (GoBack 1) model

        _ ->
            if model.startedAt == model.address.screen then
                replaceScreen (Route.Workout workout) model

            else
                move (GoBack (Address.stepsToScreen model.address + 1)) model


{-| Says which workout has the changes now.
-}
saveChanges : Workout -> Remix.Changes -> Model -> ( String, Model, Cmd Msg )
saveChanges workout changes model =
    case model.own of
        Just own ->
            putOutcome own { from = workout.id } (Remix.apply { newId = Own.newId own, findWorkout = \id -> Collection.findWorkout id model.collection } changes workout) model

        Nothing ->
            ( workout.id, { model | saveProblem = Just OwnCannotBeRead }, Cmd.none )


putOutcome : Own -> { from : String } -> Remix.Outcome -> Model -> ( String, Model, Cmd Msg )
putOutcome own { from } outcome model =
    case outcome of
        Remix.Unchanged ->
            ( from, model, Cmd.none )

        Remix.Saved workout ->
            putInPlace { from = from, to = workout.id } (Own.saveWorkout workout own) model

        Remix.BackTo { original } ->
            putInPlace { from = from, to = original } (Own.removeWorkout from own) model


{-| Wherever you go back to, and on Today, there is now the other workout.
-}
putInPlace : { from : String, to : String } -> Own -> Model -> ( String, Model, Cmd Msg )
putInPlace change own model =
    let
        ( changed, cmd ) =
            ( { model
                | own = Just own
                , saveProblem = Nothing
                , leftAt = List.map (\left -> { left | became = Address.map (withWorkout change) left.became }) model.leftAt
                , briefing = Briefing.becomes change model.briefing
                , startedAt =
                    if model.startedAt == model.address.screen then
                        model.startedAt

                    else
                        withWorkout change model.startedAt
              }
                |> withCollection (withOwn (Just own) model.downloaded)
            , Storage.saveOwn own
            )
                |> (if Maybe.map .id (recommendedToday model) == Just change.from then
                        changeChoices (Choices.showChanged { workout = change.to })

                    else
                        identity
                   )
                |> recordToday
    in
    ( change.to, changed, cmd )


withWorkout : { from : String, to : String } -> Route -> Route
withWorkout { from, to } route =
    case route of
        Route.Workout id ->
            if id == from then
                Route.Workout to

            else
                route

        Route.WorkoutExercise place ->
            if place.workout == from then
                Route.WorkoutExercise { place | workout = to }

            else
                route

        _ ->
            route


stayWith : { from : String, to : String } -> Model -> ( Model, Cmd Msg )
stayWith change model =
    let
        address : Address
        address =
            Address.map (withWorkout change) model.address
    in
    if address == model.address then
        ( model, Cmd.none )

    else
        ( { model
            | address = address
            , startedAt =
                if model.startedAt == model.address.screen then
                    address.screen

                else
                    model.startedAt
          }
        , Nav.replaceUrl model.key (Address.toHref address)
        )


{-| When you are done with the changes, and not before: on the way to another remix, yours can be the same as one
that you have.
-}
mergeTwinOnClosing : { next : Address } -> Model -> ( Model, Cmd Msg )
mergeTwinOnClosing { next } model =
    let
        changedOn : Route -> Maybe Workout
        changedOn route =
            case route of
                Route.Today ->
                    recommendedToday model

                Route.Workout id ->
                    Collection.findWorkout id model.collection

                _ ->
                    Nothing
    in
    if Address.beside next == Address.beside model.address then
        ( model, Cmd.none )

    else
        let
            changing : Maybe Workout
            changing =
                case Address.beside model.address of
                    Just (SheetOfScreen Address.ChangeSheet) ->
                        changedOn model.address.screen

                    Just (SheetOfPage route Address.ChangeSheet) ->
                        changedOn route

                    _ ->
                        Nothing
        in
        changing
            |> Maybe.map (\{ id } -> mergeTwin id model |> (\( _, merged, cmd ) -> ( merged, cmd )))
            |> Maybe.withDefault ( model, Cmd.none )


mergeTwin : String -> Model -> ( String, Model, Cmd Msg )
mergeTwin id model =
    case Maybe.map2 Tuple.pair model.own (Collection.findWorkout id model.collection |> Maybe.andThen (Remix.twin model.collection.workouts)) of
        Just ( own, twin ) ->
            putInPlace { from = id, to = twin.id } (Own.removeWorkout id own) model

        Nothing ->
            ( id, model, Cmd.none )


performWorkoutEditor : WorkoutEditor.Effect -> Model -> ( Model, Cmd Msg )
performWorkoutEditor effect model =
    case effect of
        WorkoutEditor.NoEffect ->
            ( model, Cmd.none )

        WorkoutEditor.Save workout ->
            saveWorkout workout model

        WorkoutEditor.Delete id ->
            deleteOwn Own.removeWorkout Route.Workout Route.Workouts id model


{-| You open the editor from the page of a workout or from Today. Going back there leads to what you saved.
-}
saveWorkout : Workout -> Model -> ( Model, Cmd Msg )
saveWorkout workout model =
    case ( model.isLeavingEditor, model.own ) of
        ( False, Just own ) ->
            let
                id : String
                id =
                    if Own.isOwn workout.id then
                        workout.id

                    else
                        Own.newId own

                outcome : Remix.Outcome
                outcome =
                    Remix.save
                        { id = id
                        , before = Collection.findWorkout workout.id model.collection
                        , findWorkout = \other -> Collection.findWorkout other model.collection
                        , findBlock = \block -> Collection.findBlock block model.collection
                        }
                        workout

                ( changed, put, savePut ) =
                    putOutcome own { from = workout.id } outcome { model | isLeavingEditor = True }

                ( saved, left, saveMerged ) =
                    mergeTwin changed put
            in
            (if model.address.screen == Route.NewWorkout || model.startedAt == model.address.screen then
                let
                    page : Route
                    page =
                        Route.Workout saved
                in
                replaceScreen page left

             else
                goBack (Address.stepsToScreen model.address + 1) left
            )
                |> Tuple.mapSecond (\leave -> Cmd.batch [ savePut, saveMerged, leave ])

        _ ->
            ( model, Cmd.none )


performBlockEditor : BlockEditor.Effect -> Model -> ( Model, Cmd Msg )
performBlockEditor effect model =
    case effect of
        BlockEditor.NoEffect ->
            ( model, Cmd.none )

        BlockEditor.Save block ->
            saveOwn Own.saveBlock Route.Block block model

        BlockEditor.Delete id ->
            deleteOwn Own.removeBlock Route.Block Route.Blocks id model


performExerciseEditor : ExerciseEditor.Effect -> Model -> ( Model, Cmd Msg )
performExerciseEditor effect model =
    case effect of
        ExerciseEditor.NoEffect ->
            ( model, Cmd.none )

        ExerciseEditor.Save exercise ->
            saveOwn Own.saveExercise Route.Exercise exercise model

        ExerciseEditor.Delete id ->
            deleteOwn Own.removeExercise Route.Exercise Route.Library id (withoutExercise id model)


saveOwn : ({ a | id : String } -> Own -> Own) -> (String -> Route) -> { a | id : String } -> Model -> ( Model, Cmd Msg )
saveOwn save toPage item =
    changeOwn
        (\own ->
            let
                id : String
                id =
                    if Own.isOwn item.id then
                        item.id

                    else
                        Own.newId own
            in
            ( save { item | id = id } own, SavedAs (toPage id) )
        )


deleteOwn : (String -> Own -> Own) -> (String -> Route) -> Route -> String -> Model -> ( Model, Cmd Msg )
deleteOwn remove toPage list id =
    changeOwn (\own -> ( remove id own, Deleted { page = toPage id, list = list } ))


{-| What is not saved yet follows the blocks as they are now. An old copy could make a workout that cannot be
read once it is saved.
-}
withCollection : Collection -> Model -> Model
withCollection collection model =
    { model
        | collection = collection
        , workoutEditor = model.workoutEditor |> Maybe.map (Tuple.mapSecond (\editor -> { editor | blocks = List.filterMap (refresh { before = model.collection, now = collection }) editor.blocks }))
    }


{-| Not what you are editing.
-}
refresh : { before : Collection, now : Collection } -> Block -> Maybe Block
refresh { before, now } block =
    Collection.findBlock block.id now
        |> Maybe.map
            (\found ->
                if Collection.findBlock block.id before == Just block then
                    found

                else
                    block
            )


withoutExercise : String -> Model -> Model
withoutExercise id model =
    let
        unless : (editor -> Bool) -> ( Route, editor ) -> Maybe ( Route, editor )
        unless uses ( route, editor ) =
            if route /= model.address.screen && uses editor then
                Nothing

            else
                Just ( route, editor )
    in
    { model
        | workoutEditor = model.workoutEditor |> Maybe.andThen (unless (.blocks >> List.any (Block.uses id)))
        , blockEditor = model.blockEditor |> Maybe.andThen (unless (.block >> Block.uses id))
        , exerciseEditor = model.exerciseEditor |> Maybe.andThen (unless (.exercise >> Exercise.needs id))
    }


type Change
    = SavedAs Route
    | Deleted { page : Route, list : Route }


{-| The editor closes once its address is gone. Until then a second tap does nothing.
-}
changeOwn : (Own -> ( Own, Change )) -> Model -> ( Model, Cmd Msg )
changeOwn change model =
    case ( model.isLeavingEditor, Maybe.map change model.own ) of
        ( False, Just ( own, made ) ) ->
            let
                ( left, leave ) =
                    leaveEditor made { model | isLeavingEditor = True }
            in
            ( { left | own = Just own, saveProblem = Nothing } |> withCollection (withOwn (Just own) model.downloaded)
            , Cmd.batch [ Storage.saveOwn own, leave ]
            )
                |> recordToday

        _ ->
            ( model, Cmd.none )


{-| You open the editor from the page of what you edit, so that page is the one before it. Only when the app
started on one of the two, there may be nothing to go back to. What is open beside the editor goes first.
-}
leaveEditor : Change -> Model -> ( Model, Cmd Msg )
leaveEditor change ({ startedAt, address } as model) =
    let
        toEditor : Int
        toEditor =
            Address.stepsToScreen address
    in
    case change of
        SavedAs page ->
            if startedAt /= address.screen && isEditorOf page address.screen then
                goBack (toEditor + 1) model

            else
                replaceScreen page model

        Deleted { page, list } ->
            if startedAt /= address.screen && startedAt /= page then
                goBack
                    (if List.head model.leftAt |> Maybe.map (.address >> .screen) |> (==) (Just Route.Today) then
                        toEditor + 1

                     else
                        toEditor + 2
                    )
                    model

            else
                replaceScreen list model


replaceScreen : Route -> Model -> ( Model, Cmd Msg )
replaceScreen next ({ address } as model) =
    let
        started : Model
        started =
            if model.startedAt == address.screen then
                { model | startedAt = next }

            else
                model
    in
    case Address.stepsToScreen address of
        0 ->
            ( started, Nav.replaceUrl model.key (Route.toHref next) )

        steps ->
            goBack steps { started | closing = ClosingToReplaceScreen next }


isEditorOf : Route -> Route -> Bool
isEditorOf page editor =
    case editor of
        Route.EditWorkout id ->
            page == Route.Workout id

        Route.EditBlock id ->
            page == Route.Block id

        Route.EditExercise id ->
            page == Route.Exercise id

        _ ->
            False


performTimer : Timer.Effect -> Model -> ( Model, Cmd Msg )
performTimer effect model =
    case effect of
        Timer.NoEffect ->
            ( model, Cmd.none )

        Timer.StartClock format ->
            startClock (Clock.runTimer format) model


performClock : Clock.Effect -> Model -> ( Model, Cmd Msg )
performClock effect model =
    case effect of
        Clock.NoEffect ->
            ( model, Cmd.none )

        Clock.PlayCue cue ->
            ( model, Sound.play cue )

        Clock.ReachCue cue ->
            ( model, Sound.reach cue )

        Clock.GoBack ->
            leaveClock model

        Clock.Stop ->
            leaveClock { model | clock = Nothing, stoppedClock = model.clock }


leaveClock : Model -> ( Model, Cmd Msg )
leaveClock model =
    move (GoBack (Address.stepsToScreen model.address + 1)) model


shownClock : Model -> Maybe Clock.Model
shownClock { clock, stoppedClock } =
    [ clock, stoppedClock ] |> List.filterMap identity |> List.head


view : Model -> Browser.Document Msg
view model =
    let
        screen : Route
        screen =
            screenOf model

        around : { rail : Html Msg, panel : Html Msg, sheet : Html Msg, tabs : Html Msg }
        around =
            if isWide model then
                { rail = viewRail model.address, panel = viewSidePanel model, sheet = Html.text "", tabs = Html.text "" }

            else
                { rail = Html.text "", panel = Html.text "", sheet = viewSheet Sheet.OverScreen model, tabs = viewTabs screen }
    in
    { title = "Coach"
    , body =
        [ if screen == Route.Clock then
            Html.text ""

          else
            viewBehindStatusBar screen
        , Html.div
            (Attr.class "flex min-h-0 flex-1 overflow-clip"
                :: (if screen == Route.Clock then
                        [ Attr.class "safe-area", shownClock model |> Maybe.map Clock.colours |> Maybe.withDefault (Attr.class "") ]

                    else
                        [ Attr.class "safe-area-sides" ]
                   )
            )
            [ around.rail
            , Html.div
                [ Attr.class "flex min-w-0 flex-1 flex-col"
                , Attr.class
                    (if hasPrimaryBeside model then
                        "primary-beside"

                     else
                        ""
                    )
                ]
                [ viewPage model ScreenPane screen ]
            , around.panel
            ]
        , around.sheet
        , if screen == Route.Clock then
            -- Stays in the page, because ios.ts measures it.
            Html.div [ Attr.id barId, Attr.hidden True ] []

          else
            Html.div
                [ Attr.id barId
                , Attr.class "material-bar"
                , Attr.class
                    (if isWide model then
                        "below-rail"

                     else
                        ""
                    )
                ]
                [ viewSaveProblem model.saveProblem
                , Banner.view { onClose = NoticeClosed, onUpdate = UpdateAccepted } (noticeToShow model)
                , model.clock |> Maybe.map (Clock.viewBar >> Html.map ClockMsg) |> Maybe.withDefault (Html.text "")
                , around.tabs
                ]
        ]
    }


{-| A restart would lose a clock, and what you typed in an editor.
-}
noticeToShow : Model -> Maybe Notice
noticeToShow ({ workoutEditor, blockEditor, exerciseEditor } as model) =
    if model.notice == Just WaitsForRestart && (model.clock /= Nothing || workoutEditor /= Nothing || blockEditor /= Nothing || exerciseEditor /= Nothing) then
        Nothing

    else
        model.notice


{-| UI/ios.ts looks for it.
-}
barId : String
barId =
    "bar"


{-| Keyed around what scrolls, so that every new page starts at its top.
-}
viewPage : Model -> Pane -> Route -> Html Msg
viewPage model pane route =
    let
        ( corners, landmark ) =
            case pane of
                ScreenPane ->
                    ( viewCorners model route, Html.main_ )

                PanelPane ->
                    ( viewPanelCorners model route, Html.div )
    in
    Keyed.node "div"
        [ Attr.class "flex min-h-0 flex-1 flex-col pane" ]
        [ ( Route.toHref route
          , Html.div
                [ Attr.id (paneId pane)
                , Attr.class "min-h-0 flex-1 scroll-pt-12 overflow-y-auto"
                , Events.on "pointerdown" (scrolledFrom pane model.scrolledTo)

                -- Without a finger or a mouse, as with a keyboard or a screen reader.
                , Events.on "scrollend" (scrolledFrom pane model.scrolledTo)
                ]
                [ Html.div
                    [ Attr.class "flex min-h-full flex-col"
                    , Attr.attribute "data-screen"
                        (if isFirstOfTab route then
                            "first"

                         else
                            "opened"
                        )
                    ]
                    [ corners, landmark [ Attr.class "flex flex-1 flex-col" ] [ viewScreen model route ] ]
                ]
          )
        ]


{-| Two buttons that both say "Start workout" would look the same. The one you opened last counts.
-}
hasPrimaryBeside : Model -> Bool
hasPrimaryBeside model =
    case pageBeside model of
        Just (Route.Workout _) ->
            True

        _ ->
            False


viewSidePanel : Model -> Html Msg
viewSidePanel model =
    let
        panel : List (Html Msg) -> Html Msg
        panel =
            Html.aside [ Attr.id sidePanelId, Attr.tabindex -1, Attr.attribute "aria-label" "Side panel", Attr.class "flex w-96 shrink-0 flex-col material-side-panel rounded-side-panel" ]
    in
    case Address.beside model.address of
        Nothing ->
            Html.text ""

        Just (Page route) ->
            panel [ viewPage model PanelPane route ]

        Just _ ->
            panel [ viewSheet Sheet.InSidePanel model ]


viewSheet : Sheet.Place -> Model -> Html Msg
viewSheet place model =
    (case Address.beside model.address of
        Just (SheetOfScreen sheet) ->
            viewSheetOf sheet model.address.screen place model

        Just (SheetOfPage route sheet) ->
            viewSheetOf sheet route place model

        _ ->
            Nothing
    )
        |> Maybe.withDefault (Html.text "")


sidePanelId : String
sidePanelId =
    "side-panel"


{-| Today and the list of workouts share one filter.
-}
viewSheetOf : Address.Sheet -> Route -> Sheet.Place -> Model -> Maybe (Html Msg)
viewSheetOf sheet route place model =
    let
        viewChanges : Workout -> Html Msg
        viewChanges workout =
            Briefing.viewSheet place model.links model.collection.exercises workout model.briefing |> Html.map BriefingMsg
    in
    case ( sheet, route ) of
        ( Address.FilterSheet, Route.Today ) ->
            FilterSheet.viewSheet place
                model.links
                { whenNotSet = Just Filter.init
                , equipment = model.collection.equipment
                , found = List.length (WorkoutOfTheDay.fitting model.filterSheet.filter (workoutsForToday model))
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
                model.links
                { whenNotSet = Nothing
                , equipment = model.collection.equipment
                , found = List.length (WorkoutList.found model.filterSheet.filter model.collection.workouts model.workoutList)
                , show = \count -> "Show " ++ Workout.countName count
                }
                model.filterSheet
                |> Html.map FilterMsg
                |> Just

        ( Address.ChangeSheet, Route.Today ) ->
            recommendedToday model |> Maybe.map viewChanges

        ( Address.ChangeSheet, Route.Workout id ) ->
            Collection.findWorkout id model.collection |> Maybe.map viewChanges

        _ ->
            Nothing


{-| On a wide screen the settings are in the rail, and the filters at the right, beside the panel they open.
-}
viewCorners : Model -> Route -> Html Msg
viewCorners model route =
    if route == Route.Clock then
        Html.text ""

    else
        let
            filters : Html Msg
            filters =
                if hasFilters route then
                    viewFilterButton model

                else
                    Html.text ""

            ( left, right ) =
                if isWide model then
                    ( Html.text "", filters )

                else if route == Route.Settings then
                    ( Html.text "", Html.text "" )

                else
                    ( filters, Link.icon { label = "Settings", icon = Icon.gear, href = Route.toHref Route.Settings } )
        in
        viewInCorners route
            (if isFirstOfTab route then
                left

             else
                viewBack
            )
            [ viewScreenAction model route, right ]


hasFilters : Route -> Bool
hasFilters route =
    route == Route.Today || route == Route.Workouts


viewFilterButton : Model -> Html Msg
viewFilterButton { address, collection, filterSheet } =
    FilterSheet.viewButton { isOpen = Address.beside address == Just (SheetOfScreen Address.FilterSheet) } collection.equipment filterSheet |> Html.map FilterMsg


viewSettingsOpener : Address -> Html Msg
viewSettingsOpener address =
    if address.screen == Route.Settings then
        Html.text ""

    else
        let
            isOpen : Bool
            isOpen =
                Address.beside address == Just (Page Route.Settings)
        in
        Button.opener
            { label = "Settings"
            , icon = Icon.gear
            , count = 0
            , isOpen = isOpen
            , onPress =
                if isOpen then
                    ClosePressed

                else
                    SettingsPressed
            }


{-| Going back from the first page would only close the panel.
-}
viewPanelCorners : Model -> Route -> Html Msg
viewPanelCorners model route =
    viewInCorners route
        (if Address.stepsToScreen model.address > 1 then
            viewBack

         else
            Html.text ""
        )
        [ viewScreenAction model route
        , Button.icon { label = "Close", icon = Html.span [ Attr.class "text-icon" ] [ Icon.close ], onPress = ClosePressed }
        ]


viewBack : Html Msg
viewBack =
    Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed }


viewInCorners : Route -> Html msg -> List (Html msg) -> Html msg
viewInCorners route left right =
    Html.header
        [ Attr.class "mx-auto w-full max-w-page toolbar"
        , Attr.class
            (if isOnHero route then
                "text-on-hero"

             else
                "text-ink"
            )
        ]
        [ Html.div [ Attr.class "left-1 toolbar-group material-floating rounded-floating" ] [ left ]
        , Html.div [ Attr.class "right-1 toolbar-group material-floating rounded-floating" ] right
        ]


viewScreenAction : Model -> Route -> Html Msg
viewScreenAction { collection, own } route =
    let
        viewEdit : String -> (String -> Collection -> Maybe a) -> (String -> Route) -> String -> Html Msg
        viewEdit label find toEditor id =
            find id collection
                |> Maybe.map (\_ -> Link.icon { label = label, icon = Icon.edit, href = Route.toHref (toEditor id) })
                |> Maybe.withDefault (Html.text "")

        viewDelete : Msg -> String -> Html Msg
        viewDelete onPress id =
            if own /= Nothing && Own.isOwn id then
                Button.icon { label = "Delete", icon = Icon.delete, onPress = onPress }

            else
                Html.text ""
    in
    case route of
        Route.Workout id ->
            viewEdit "Edit" Collection.findWorkout Route.EditWorkout id

        Route.Block id ->
            if (Collection.known collection).blocks |> List.any (.id >> (==) id) then
                viewEdit (editLabel id) Collection.findBlock Route.EditBlock id

            else
                -- You edit a block that only one workout has in the editor of that workout.
                Html.text ""

        Route.Exercise id ->
            viewEdit (editLabel id) Collection.findExercise Route.EditExercise id

        Route.WorkoutExercise { exercise } ->
            viewEdit (editLabel exercise) Collection.findExercise Route.EditExercise exercise

        Route.EditWorkout id ->
            viewDelete (WorkoutEditorMsg WorkoutEditor.DeletePressed) id

        Route.EditBlock id ->
            viewDelete (BlockEditorMsg BlockEditor.DeletePressed) id

        Route.EditExercise id ->
            viewDelete (ExerciseEditorMsg ExerciseEditor.DeletePressed) id

        Route.Blocks ->
            Link.icon { label = "New block", icon = Icon.plus, href = Route.toHref Route.NewBlock }

        _ ->
            Html.text ""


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


viewScreen : Model -> Route -> Html Msg
viewScreen model route =
    case route of
        Route.Today ->
            model.date
                |> Maybe.map
                    (\date ->
                        Today.view model.links
                            date
                            model.filterSheet
                            { workouts = workoutsForToday model
                            , changed = changedToday model
                            , trained = trainedBefore date model
                            , history = Maybe.withDefault History.none model.history
                            , findWorkout = \id -> Collection.findWorkout id model.collection
                            , viewBriefing = \workout -> Briefing.viewBriefing model.links Html.h3 model.collection.exercises workout model.briefing |> List.map (Html.map BriefingMsg)
                            , viewStart = \workout -> Briefing.viewStart workout model.briefing |> Html.map BriefingMsg
                            , toMsg = TodayMsg
                            }
                            model.today
                    )
                |> Maybe.withDefault (Html.text "")

        Route.Workouts ->
            WorkoutList.view model.links model.collection.equipment model.filterSheet.filter model.collection.workouts model.workoutList |> Html.map WorkoutListMsg

        Route.Workout id ->
            Collection.findWorkout id model.collection
                |> Maybe.map (\workout -> Briefing.view model.links model.collection.exercises workout model.briefing |> Html.map BriefingMsg)
                |> Maybe.withDefault viewNotFound

        Route.WorkoutExercise { workout, blockNumber, exercise } ->
            Collection.findExercise exercise model.collection
                |> Maybe.map
                    (Exercises.view model.links
                        (Collection.findWorkout workout model.collection
                            |> Maybe.andThen (\found -> Briefing.inBlock model.collection.exercises blockNumber found model.briefing)
                        )
                        model.collection
                        >> Html.map BriefingMsg
                    )
                |> Maybe.withDefault viewNotFound

        Route.NewWorkout ->
            viewWorkoutEditor { title = "New workout", composed = composedWorkouts model } model

        Route.EditWorkout _ ->
            viewWorkoutEditor { title = "Edit workout", composed = [] } model

        Route.Blocks ->
            Blocks.viewList model.links model.collection.blocks

        Route.Block id ->
            Collection.findBlock id model.collection
                |> Maybe.map (viewBlock model)
                |> Maybe.withDefault viewNotFound

        Route.NewBlock ->
            viewBlockEditor { title = "New block", usedBy = [], breaks = always [] } model

        Route.EditBlock id ->
            viewBlockEditor { title = editorTitle "block" id, usedBy = Collection.blockUsers id model.collection |> List.map .name, breaks = brokenByOwn id model.collection } model

        Route.NewExercise ->
            viewExerciseEditor { title = "New exercise", usedBy = [] } model

        Route.EditExercise id ->
            viewExerciseEditor { title = editorTitle "exercise" id, usedBy = Collection.exerciseUsers id model.collection } model

        Route.Library ->
            Library.view (wiki model.downloaded) model.collection.exercises model.library |> Html.map LibraryMsg

        Route.Exercise id ->
            Collection.findExercise id model.collection
                |> Maybe.map (Exercises.view model.links Nothing model.collection)
                |> Maybe.withDefault viewNotFound

        Route.Timer ->
            Timer.view model.links model.timer |> Html.map TimerMsg

        Route.Wiki ->
            Wiki.viewIntroduction (wiki model.downloaded)

        Route.Article id ->
            Wiki.Library.find id
                |> Maybe.map (Wiki.viewArticle (wiki model.downloaded))
                |> Maybe.withDefault viewNotFound

        Route.Clock ->
            shownClock model
                |> Maybe.map (Clock.view model.links >> Html.map ClockMsg)
                |> Maybe.withDefault (Html.text "")

        Route.Settings ->
            Settings.view model.links
                { onChooseLook = LookChosen
                , onLeavePreview = PreviewLeft
                , onOpenPreview = PreviewOpened
                , onForgetPreview = PreviewForgotten
                }
                model.look
                model.running


recommendedToday : Model -> Maybe Workout
recommendedToday model =
    model.date |> Maybe.andThen (\date -> Today.recommended date (trainedBefore date model) model.filterSheet { workouts = workoutsForToday model, changed = changedToday model } model.today)


changedToday : Model -> Maybe Workout
changedToday { choices, collection } =
    choices |> Maybe.andThen Choices.changed |> Maybe.andThen (\id -> Collection.findWorkout id collection)


trainedBefore : Date -> Model -> Maybe Trained
trainedBefore date { collection, results } =
    results |> Maybe.andThen (Steering.trainedBefore date (Collection.known collection).exercises)


workoutsForToday : Model -> List Workout
workoutsForToday { date, choices, collection, filterSheet } =
    Maybe.map2 (\day -> Choices.among collection >> WorkoutOfTheDay.withComposed day filterSheet.filter) date choices
        |> Maybe.withDefault []


composedWorkouts : Model -> List Workout
composedWorkouts { date, filterSheet, collection } =
    case date of
        Just day ->
            Composer.compose (Date.toRataDie day) (Maybe.withDefault Filter.init filterSheet.filter) collection
                |> Favourites.first filterSheet.favourites

        Nothing ->
            []


editorTitle : String -> String -> String
editorTitle thing id =
    if Own.isOwn id then
        "Edit " ++ thing

    else
        "Your own version"


{-| What is in the library stays as it is: you change a copy.
-}
editLabel : String -> String
editLabel id =
    if Own.isOwn id then
        "Edit"

    else
        "Make my own version"


viewWorkoutEditor : { title : String, composed : List Workout } -> Model -> Html Msg
viewWorkoutEditor options model =
    viewEditor model
        (model.workoutEditor
            |> Maybe.map (\( _, editor ) -> WorkoutEditor.view model.links options model.collection editor |> Html.map WorkoutEditorMsg)
        )


viewBlock : Model -> Block -> Html msg
viewBlock { links, collection } block =
    Blocks.viewBlock links
        { paired = List.filter (Block.arePaired block) collection.blocks
        , workouts = Collection.blockUsers block.id collection
        }
        block


{-| A block from the library stays as it is, because you change a copy.
-}
brokenByOwn : String -> Collection -> Block -> List String
brokenByOwn id collection block =
    if Own.isOwn id then
        Collection.brokenBy block collection |> List.map .name

    else
        []


viewBlockEditor : { title : String, usedBy : List String, breaks : Block -> List String } -> Model -> Html Msg
viewBlockEditor options model =
    viewEditor model
        (model.blockEditor
            |> Maybe.map
                (\( _, editor ) ->
                    BlockEditor.view model.links options { exercises = model.collection.exercises, blocks = model.collection.blocks } editor
                        |> Html.map BlockEditorMsg
                )
        )


viewExerciseEditor : { title : String, usedBy : List String } -> Model -> Html Msg
viewExerciseEditor options model =
    viewEditor model
        (model.exerciseEditor
            |> Maybe.map (\( _, editor ) -> ExerciseEditor.view model.links options { equipment = model.collection.equipment, offered = model.collection.exercises, known = (Collection.known model.collection).exercises } editor |> Html.map ExerciseEditorMsg)
        )


viewEditor : Model -> Maybe (Html Msg) -> Html Msg
viewEditor model editor =
    if model.own == Nothing then
        Screen.view (Html.text "Your own")
            [ Screen.message [ Html.text ownCannotBeRead ] ]

    else
        Maybe.withDefault viewNotFound editor


ownCannotBeRead : String
ownCannotBeRead =
    "What you saved before cannot be read. Nothing is saved now, so that it is not lost. Start the app again."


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
            ownCannotBeRead


{-| Your own exercises stay out: one called “Rest” would take over a word of the wiki.
-}
wiki : Collection -> Contents
wiki { equipment, exercises } =
    let
        contents : Contents
        contents =
            Wiki.Library.contents
    in
    { contents | equipment = equipment, exercises = exercises }


viewNotFound : Html msg
viewNotFound =
    Screen.view (Html.text "Not found") [ Screen.message [ Html.text "This is not in the app any more." ] ]


{-| The tabs of a wide screen, beside it.
-}
viewRail : Address -> Html Msg
viewRail address =
    Html.nav [ Attr.class "w-20 shrink-0 items-center gap-3 overflow-y-auto py-3 tab-rail material-floating rounded-floating" ]
        [ Html.div [ Attr.class "flex flex-1 flex-col gap-1 self-stretch" ] (List.map (viewRailTab address.screen) tabs)
        , viewSettingsOpener address
        ]


type alias Tab =
    { route : Route, label : String, icon : Html Msg }


tabs : List Tab
tabs =
    [ { route = Route.Today, label = "Today", icon = Icon.calendar }
    , { route = Route.Workouts, label = "Workouts", icon = Icon.clipboard }
    , { route = Route.Timer, label = "Timer", icon = Icon.stopwatch }
    , { route = Route.Library, label = "Library", icon = Icon.book }
    ]


viewTabs : Route -> Html Msg
viewTabs current =
    Html.nav [ Attr.class "tab-bar material-floating rounded-floating" ] (List.map (viewTab current) tabs)


viewTab : Route -> Tab -> Html Msg
viewTab current tab =
    let
        ( look, state ) =
            lookOfTab current tab
    in
    Html.a (Attr.href (Route.toHref tab.route) :: Attr.class "flex min-h-tab flex-1 items-center justify-center" :: state)
        [ Html.span [ Attr.class "flex w-full flex-col items-center py-1.5 rounded-tab", look ] [ tab.icon, Html.span [ Attr.class "text-tab" ] [ Html.text tab.label ] ] ]


viewRailTab : Route -> Tab -> Html Msg
viewRailTab current tab =
    let
        ( look, state ) =
            lookOfTab current tab
    in
    Html.a (Attr.href (Route.toHref tab.route) :: Attr.class "flex min-h-tab shrink-0 flex-col items-center justify-center gap-1" :: state)
        [ Html.span [ Attr.class "rounded-tab px-4 py-1", look ] [ tab.icon ]
        , Html.span [ Attr.class "text-tab" ] [ Html.text tab.label ]
        ]


lookOfTab : Route -> Tab -> ( Html.Attribute msg, List (Html.Attribute msg) )
lookOfTab current { route } =
    if tabOf current == Just route then
        ( Attr.class "tab-chosen", [ Attr.attribute "aria-current" "page" ] )

    else
        ( Attr.class
            -- The colours of the clock have only one for what is on them.
            (if current == Route.Clock then
                ""

             else
                "text-ink-soft"
            )
        , []
        )


isFirstOfTab : Route -> Bool
isFirstOfTab route =
    tabOf route == Just route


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

        Route.WorkoutExercise _ ->
            Just Route.Workouts

        Route.NewWorkout ->
            Just Route.Workouts

        Route.EditWorkout _ ->
            Just Route.Workouts

        Route.Blocks ->
            Just Route.Workouts

        Route.Block _ ->
            Just Route.Workouts

        Route.NewBlock ->
            Just Route.Workouts

        Route.EditBlock _ ->
            Just Route.Workouts

        Route.Timer ->
            Just Route.Timer

        Route.Library ->
            Just Route.Library

        Route.Exercise _ ->
            Just Route.Library

        Route.NewExercise ->
            Just Route.Library

        Route.EditExercise _ ->
            Just Route.Library

        Route.Wiki ->
            Just Route.Library

        Route.Article _ ->
            Just Route.Library

        Route.Settings ->
            Nothing

        Route.Clock ->
            Nothing
