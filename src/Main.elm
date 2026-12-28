module Main exposing (Closing, Flags, Left, Model, Msg, Panes, PreparedFrom, RecommendedFrom, RemovedBlock, Replacing, SaveProblem, Window, main)

import Address exposing (Address, Beside(..), Move(..))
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
import Clock.Notification exposing (Notification)
import Clock.Page as Clock
import Clock.Phone as Phone
import Clock.Sound as Sound
import Date exposing (Date)
import Distinct
import Exercises.EquipmentLibrary
import Exercises.Library
import Exercises.Page as Exercises
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Html.Keyed as Keyed
import Json.Decode as Decode exposing (Decoder)
import Json.Encode exposing (Value)
import Library.Collection as Collection exposing (Collection)
import Library.Entry as Entry exposing (Entry)
import Library.Own as Own exposing (Own)
import Library.Page as Library
import Library.Storage as Storage
import NonEmpty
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
import Today.Steering as Steering exposing (Trained)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.DeleteQuestion as DeleteQuestion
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
import Workouts.Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.FilterSheet as FilterSheet
import Workouts.Library
import Workouts.ListPage as WorkoutList
import Workouts.Listed as Listed exposing (Listed)
import Workouts.Page as Briefing
import Workouts.Remix as Remix
import Workouts.Results as Results exposing (Results)
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)


type alias Model =
    { key : Nav.Key
    , startedAt : Route
    , address : Address
    , window : Window
    , scrolledTo : Panes Float
    , leftAt : List Left
    , askingToDelete : Maybe Route
    , closing : Closing
    , downloaded : Collection
    , own : Maybe Own
    , collection : Collection
    , listed : List Listed
    , entries : List Entry
    , links : Links Route
    , saveProblem : Maybe SaveProblem
    , date : Maybe Date
    , choices : Maybe Choices
    , history : Maybe History
    , results : Maybe Results
    , prepared : Remembered PreparedFrom (Maybe WorkoutOfTheDay.Prepared)
    , recommendations : Remembered RecommendedFrom (List Workout)
    , today : Today.Model
    , filterSheet : FilterSheet.Model
    , workoutList : WorkoutList.Model
    , blockList : BlockList.Model
    , briefing : Briefing.Model
    , removedBlock : Maybe RemovedBlock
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


{-| Until you change something else or leave the screen, you can have it back.
-}
type alias RemovedBlock =
    { number : Int, name : String, ownBefore : Own, undo : Replacing }


type alias PreparedFrom =
    { choices : Maybe Choices, collection : Collection }


type alias RecommendedFrom =
    { date : Maybe Date, preparedFrom : PreparedFrom, trained : Maybe Trained, filter : Maybe Filter, favourites : Favourites }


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
    | BlockListMsg BlockList.Msg
    | AddToTodayMsg AddToToday.Msg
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
    | DeletePressed Route
    | DeleteCancelled
    | DeleteConfirmed Route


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

        collection : Collection
        collection =
            withOwn saved.own library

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
                , askingToDelete = Nothing
                , closing = NotClosing
                , downloaded = library
                , own = saved.own
                , collection = collection
                , listed = List.map Listed.from collection.workouts
                , entries = Entry.all collection.exercises (wiki library)
                , links = Contents.links (wiki library)
                , saveProblem =
                    if saved.results == Nothing then
                        Just ResultsCannotBeRead

                    else
                        Nothing
                , date = Nothing
                , choices = saved.choices
                , history = saved.history
                , results = saved.results
                , prepared = Remembered.notYet Nothing
                , recommendations = Remembered.notYet []
                , today = Today.init
                , filterSheet = FilterSheet.init saved.filter
                , workoutList = WorkoutList.init
                , blockList = BlockList.init
                , removedBlock = Nothing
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
        , if model.clock |> Maybe.map Clock.needsTicks |> Maybe.withDefault False then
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

        BlockListMsg listMsg ->
            ( { model | blockList = BlockList.update listMsg model.blockList }, Cmd.none )

        AddToTodayMsg addMsg ->
            changeToday addMsg model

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
            let
                ( library, effect ) =
                    Library.update libraryMsg model.library
            in
            performLibrary effect { model | library = library }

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
                    ( { model | downloaded = library, links = Contents.links (wiki library) }
                        |> withCollection (withOwn model.own library)
                    , Storage.saveLibrary download
                    )
                        |> recordToday

                Nothing ->
                    ( model, Cmd.none )

        SaveFailed ->
            ( { model | saveProblem = Just PhoneCannotSave }, Cmd.none )

        SaveFailureClosed ->
            ( { model | saveProblem = Nothing }, Cmd.none )

        DeletePressed route ->
            ( { model | askingToDelete = Just route }, Cmd.none )

        DeleteCancelled ->
            ( { model | askingToDelete = Nothing }, Cmd.none )

        DeleteConfirmed route ->
            deleteOwn route model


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
recordToday ( model, cmd ) =
    let
        refreshed : Model
        refreshed =
            refreshRecommendations model
    in
    ( refreshed, cmd )
        |> record History.recommend (recommendedToday refreshed)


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
                { model | closing = NotClosing, removedBlock = Nothing }
                    |> mergeTwinOnClosing { next = address }
                    |> andThen (arriveWhereItIsNow address)


andThen : (Model -> ( Model, Cmd Msg )) -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
andThen next ( model, cmd ) =
    next model |> Tuple.mapSecond (\nextCmd -> Cmd.batch [ cmd, nextCmd ])


{-| Whatever is pushed puts the address it leaves on top, so only going back finds its own there.
-}
arriveWhereItIsNow : Address -> Model -> ( Model, Cmd Msg )
arriveWhereItIsNow address model =
    case model.leftAt of
        left :: others ->
            if left.address == address && left.became /= address then
                arriveAt left.became { model | leftAt = { left | address = left.became } :: others }
                    |> andThen (\arrived -> ( arrived, Nav.replaceUrl model.key (Address.toHref left.became) ))

            else
                arriveAt address model

        [] ->
            arriveAt address model


arriveAt : Address -> Model -> ( Model, Cmd Msg )
arriveAt address model =
    let
        ( shown, cmd ) =
            show address model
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

        Route.Block id ->
            isMissing Collection.findBlock id

        Route.Exercise id ->
            isMissing Collection.findExercise id

        _ ->
            False


{-| Another filter, or another favourite, starts from the day's own workout again.
-}
updateFilter : FilterSheet.Msg -> Model -> ( Model, Cmd Msg )
updateFilter msg model =
    let
        ( filterSheet, effect ) =
            FilterSheet.update msg model.filterSheet
    in
    (if filterSheet.filter == model.filterSheet.filter && filterSheet.favourites == model.filterSheet.favourites then
        performFilter effect { model | filterSheet = filterSheet }

     else
        performFilter effect { model | filterSheet = filterSheet, today = Today.init } |> changeChoices Choices.forgetChanged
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
            { before | askingToDelete = Nothing }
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
            goBack steps { model | closing = Closing } |> unlessClosing model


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


performLibrary : Library.Effect -> Model -> ( Model, Cmd Msg )
performLibrary effect model =
    case effect of
        Library.NoEffect ->
            ( model, Cmd.none )

        Library.OpenFilterSheet ->
            openSheet Address.FilterSheet model.address.screen model

        Library.CloseFilterSheet ->
            closeWhatIsOpen model


performWorkoutList : WorkoutList.Effect -> Model -> ( Model, Cmd Msg )
performWorkoutList effect model =
    case effect of
        WorkoutList.NoEffect ->
            ( model, Cmd.none )

        WorkoutList.OpenOneOf ( first, others ) ->
            ( model, Random.generate WorkoutPicked (Random.uniform first others) )

        WorkoutList.ClearFilter ->
            updateFilter FilterSheet.Cleared model


changeToday : AddToToday.Msg -> Model -> ( Model, Cmd Msg )
changeToday change =
    case change of
        AddToToday.AddBlock today block ->
            saveBlocks (\_ -> comeToToday) today (Remix.addBlock block today)

        AddToToday.RemoveBlock today number ->
            removeBlock today number


comeToToday : Model -> ( Model, Cmd Msg )
comeToToday model =
    if model.address.screen == Route.Today then
        followLink Route.Today model

    else
        case stepsBackTo (\{ became } -> became == Address.only Route.Today) model of
            Just steps ->
                move (GoBack steps) model

            Nothing ->
                followLink Route.Today model


stepsBackTo : (Left -> Bool) -> Model -> Maybe Int
stepsBackTo isIt { leftAt } =
    List.indexedMap (\index left -> ( index + 1, isIt left )) leftAt
        |> List.filter Tuple.second
        |> List.head
        |> Maybe.map Tuple.first


removeBlock : Workout -> Int -> Model -> ( Model, Cmd Msg )
removeBlock workout number before =
    let
        remember : String -> Model -> ( Model, Cmd Msg )
        remember remixed model =
            ( { model
                | removedBlock =
                    Maybe.map2
                        (\own { name } ->
                            { number = number
                            , name = name
                            , ownBefore = own
                            , undo =
                                { from = remixed
                                , to = workout.id
                                , renumber =
                                    \left ->
                                        if left < number then
                                            Just left

                                        else
                                            Just (left + 1)
                                }
                            }
                        )
                        before.own
                        (NonEmpty.toList workout.blocks |> List.drop number |> List.head)
              }
            , Cmd.none
            )
    in
    saveBlocks remember workout (Remix.removeBlock number workout) before


putBlockBack : Model -> ( Model, Cmd Msg )
putBlockBack model =
    case model.removedBlock of
        Just { ownBefore, undo } ->
            unlessClosing model (putInPlace [ undo ] ownBefore model |> andThen (stayWith [ undo ]))

        Nothing ->
            ( model, Cmd.none )


saveBlocks : (String -> Model -> ( Model, Cmd Msg )) -> Workout -> Maybe Remix.Edit -> Model -> ( Model, Cmd Msg )
saveBlocks next workout edit model =
    case edit of
        Just edited ->
            unlessClosing model <|
                let
                    ( remixed, saved ) =
                        saveChanges workout edited model |> mergeTwin
                in
                saved |> andThen (stayWith (replacements workout edited remixed)) |> andThen (next remixed)

        Nothing ->
            ( model, Cmd.none )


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
            unlessClosing model <|
                let
                    edit : Remix.Edit
                    edit =
                        Remix.changeExercises changes workout

                    ( remixed, saved ) =
                        saveChanges workout edit model
                in
                saved |> andThen (stayWith (replacements workout edit remixed))

        Briefing.RemoveBlock workout number ->
            removeBlock workout number model

        Briefing.UndoRemoval ->
            putBlockBack model

        Briefing.ForgetRemoval ->
            ( { model | removedBlock = Nothing }, Cmd.none )

        Briefing.ReplaceWith workout next ->
            let
                change : List Replacing
                change =
                    [ { from = workout.id, to = next.id, renumber = Just } ]
            in
            unlessClosing model (replacing change (\changed -> ( changed, Cmd.none )) model |> andThen (stayWith change))

        Briefing.SaveChangesAndLeaveExercise workout changes ->
            unlessClosing model <|
                let
                    ( remixed, saved ) =
                        saveChanges workout (Remix.changeExercises changes workout) model |> mergeTwin
                in
                saved |> andThen (leaveExercise remixed)

        Briefing.StartClock workout attempts ->
            startClock (Clock.runBlocks workout attempts) model


unlessClosing : Model -> ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
unlessClosing model changed =
    if model.closing == NotClosing then
        changed

    else
        ( model, Cmd.none )


{-| After a restart, nothing says where you came from.
-}
leaveExercise : String -> Model -> ( Model, Cmd Msg )
leaveExercise workout model =
    let
        isTodays : Bool
        isTodays =
            Maybe.map .id (recommendedToday model) == Just workout

        hasWorkout : Left -> Bool
        hasWorkout { became } =
            Address.front became == Route.Workout workout || (isTodays && Address.front became == Route.Today)
    in
    case stepsBackTo hasWorkout model of
        Just steps ->
            move (GoBack steps) model

        Nothing ->
            replaceScreen
                (if isTodays then
                    Route.Today

                 else
                    Route.Workout workout
                )
                model


saveChanges : Workout -> Remix.Edit -> Model -> ( String, ( Model, Cmd Msg ) )
saveChanges workout edit model =
    let
        replaceWith : String -> Own -> ( String, ( Model, Cmd Msg ) )
        replaceWith id own =
            ( id, putInPlace (replacements workout edit id) own model )
    in
    case model.own of
        Just own ->
            case ( Remix.recommendedAgain (Remembered.value model.recommendations) edit workout, Remix.apply { newId = Own.newId own, findWorkout = \id -> Collection.findWorkout id model.collection } edit workout ) of
                ( _, Remix.Unchanged ) ->
                    ( workout.id, ( model, Cmd.none ) )

                ( Just recommended, _ ) ->
                    replaceWith recommended.id own

                ( Nothing, Remix.Saved remix ) ->
                    replaceWith remix.id (Own.saveWorkout remix own)

                ( Nothing, Remix.BackTo { original } ) ->
                    replaceWith original (Own.removeWorkout (WarmedUp.idWithout workout.id) own)

        Nothing ->
            ( workout.id, ( { model | saveProblem = Just OwnCannotBeRead }, Cmd.none ) )


{-| Changing your remix with a warm-up that Coach put in front of it changes that remix too, where each block is one
place earlier.
-}
replacements : Workout -> Remix.Edit -> String -> List Replacing
replacements workout { renumber } to =
    let
        withoutWarmUp : String
        withoutWarmUp =
            WarmedUp.idWithout workout.id
    in
    if workout.remix /= Nothing && withoutWarmUp /= workout.id then
        [ { from = withoutWarmUp, to = to, renumber = (+) 1 >> renumber }, { from = workout.id, to = to, renumber = renumber } ]

    else
        [ { from = workout.id, to = to, renumber = renumber } ]


type alias Replacing =
    { from : String, to : String, renumber : Int -> Maybe Int }


putInPlace : List Replacing -> Own -> Model -> ( Model, Cmd Msg )
putInPlace changes own =
    replacing changes (\model -> ( withSaved own model, Storage.saveOwn own ))


{-| What is saved comes in between, as today's workout has to be found before and after.
-}
replacing : List Replacing -> (Model -> ( Model, Cmd Msg )) -> Model -> ( Model, Cmd Msg )
replacing changes save model =
    save
        { model
            | leftAt = List.map (\left -> { left | became = Address.map (withWorkouts changes) left.became }) model.leftAt
            , briefing = List.foldl Briefing.movePicks model.briefing changes
            , startedAt =
                if model.startedAt == model.address.screen then
                    model.startedAt

                else
                    withWorkouts changes model.startedAt
            , removedBlock = Nothing
        }
        |> (case List.filter (\{ from } -> Maybe.map .id (recommendedToday model) == Just from) changes of
                { to } :: _ ->
                    changeChoices (Choices.showChanged { workout = to })

                [] ->
                    identity
           )
        |> recordToday


withWorkouts : List Replacing -> Route -> Route
withWorkouts changes route =
    List.foldl withWorkout route changes


withWorkout : Replacing -> Route -> Route
withWorkout { from, to, renumber } route =
    case route of
        Route.Workout id ->
            if id == from then
                Route.Workout to

            else
                route

        Route.WorkoutExercise place ->
            if place.workout == from then
                renumber place.blockNumber
                    |> Maybe.map (\number -> Route.WorkoutExercise { place | workout = to, blockNumber = number })
                    |> Maybe.withDefault (Route.Workout to)

            else
                route

        _ ->
            route


stayWith : List Replacing -> Model -> ( Model, Cmd Msg )
stayWith changes model =
    let
        address : Address
        address =
            Address.map (withWorkouts changes) model.address
    in
    if address == model.address then
        ( model, Cmd.none )

    else
        ( { model | address = address, startedAt = withWorkouts changes model.startedAt }
        , Nav.replaceUrl model.key (Address.toHref address)
        )


{-| When you are done with the changes, and not before: on the way to another remix, yours can be the same as one
that you have.
-}
mergeTwinOnClosing : { next : Address } -> Model -> ( Model, Cmd Msg )
mergeTwinOnClosing { next } model =
    let
        isChanging : Bool
        isChanging =
            case Address.beside model.address of
                Just (SheetOfScreen Address.ChangeSheet) ->
                    True

                Just (SheetOfPage _ Address.ChangeSheet) ->
                    True

                _ ->
                    False

        changed : Maybe String
        changed =
            case Address.front model.address of
                Route.Today ->
                    recommendedToday model |> Maybe.map .id

                Route.Workout id ->
                    Just id

                _ ->
                    Nothing
    in
    case ( isChanging && Address.beside next /= Address.beside model.address, changed ) of
        ( True, Just id ) ->
            mergeTwin ( id, ( model, Cmd.none ) ) |> Tuple.second

        _ ->
            ( model, Cmd.none )


mergeTwin : ( String, ( Model, Cmd Msg ) ) -> ( String, ( Model, Cmd Msg ) )
mergeTwin ( id, ( model, cmd ) ) =
    case Maybe.map2 Tuple.pair model.own (Collection.findWorkout id model.collection |> Maybe.andThen (Remix.twin model.collection.workouts)) of
        Just ( own, twin ) ->
            ( twin.id, ( model, cmd ) |> andThen (putInPlace [ { from = id, to = twin.id, renumber = Just } ] (Own.removeWorkout id own)) )

        Nothing ->
            ( id, ( model, cmd ) )


type alias Deletable =
    { name : String, usedBy : List String, remove : Own -> Own, list : Route }


deletable : Collection -> Route -> Maybe Deletable
deletable collection route =
    let
        ifOwn : String -> Maybe Deletable -> Maybe Deletable
        ifOwn id found =
            if Own.isOwn id then
                found

            else
                Nothing
    in
    case route of
        Route.Workout id ->
            Collection.findWorkout id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = [], remove = Own.removeWorkout (WarmedUp.idWithout id), list = Route.Workouts })
                |> ifOwn (WarmedUp.idWithout id)

        Route.Block id ->
            Collection.findBlock id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = Collection.blockUsers id collection |> List.map .name, remove = Own.removeBlock id, list = Route.Blocks })
                |> ifOwn id

        Route.Exercise id ->
            Collection.findExercise id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = Collection.exerciseUsers id collection, remove = Own.removeExercise id, list = Route.Library })
                |> ifOwn id

        _ ->
            Nothing


deleteOwn : Route -> Model -> ( Model, Cmd Msg )
deleteOwn route model =
    case Maybe.map2 Tuple.pair model.own (deletable model.collection route) of
        Just ( before, { remove, list } ) ->
            let
                own : Own
                own =
                    remove before
            in
            ( withSaved own { model | askingToDelete = Nothing }, Storage.saveOwn own )
                |> andThen (leaveDeleted route { list = list })
                |> recordToday

        Nothing ->
            ( model, Cmd.none )


{-| Only when the app started on the page, there may be nothing to go back to.
-}
leaveDeleted : Route -> { list : Route } -> Model -> ( Model, Cmd Msg )
leaveDeleted route { list } model =
    if model.address.screen /= route then
        move (GoBack 1) model

    else if model.startedAt == route then
        replaceScreen list model

    else
        move (GoBack (Address.stepsToScreen model.address + 1)) model


withSaved : Own -> Model -> Model
withSaved own model =
    { model | own = Just own, saveProblem = Nothing, removedBlock = Nothing }
        |> withCollection (withOwn (Just own) model.downloaded)


withCollection : Collection -> Model -> Model
withCollection collection model =
    { model
        | collection = collection
        , listed = List.map Listed.from collection.workouts
        , entries = Entry.all collection.exercises (wiki model.downloaded)
    }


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
                , model.askingToDelete |> Maybe.andThen (viewDeleteQuestion model.collection) |> Maybe.withDefault (Html.text "")
                , Banner.view { onClose = NoticeClosed, onUpdate = UpdateAccepted } (noticeToShow model)
                , model.clock |> Maybe.map (Clock.viewBar >> Html.map ClockMsg) |> Maybe.withDefault (Html.text "")
                , around.tabs
                ]
        ]
    }


{-| A restart would lose a clock.
-}
noticeToShow : Model -> Maybe Notice
noticeToShow model =
    if model.notice == Just WaitsForRestart && model.clock /= Nothing then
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
                , Attr.class "min-h-0 flex-1 scroll-pt-15 overflow-y-auto"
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
                , found = List.length (Distinct.byId (Remembered.value model.recommendations))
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
                , found = List.length (WorkoutList.found model.filterSheet.filter model.listed model.workoutList)
                , show = \count -> "Show " ++ Workout.countName count
                }
                model.filterSheet
                |> Html.map FilterMsg
                |> Just

        ( Address.FilterSheet, Route.Library ) ->
            Library.viewFilterSheet place model.links model.entries model.library
                |> Html.map LibraryMsg
                |> Just

        ( Address.ChangeSheet, Route.Today ) ->
            recommendedToday model |> Maybe.map viewChanges

        ( Address.ChangeSheet, Route.Workout id ) ->
            Collection.findWorkout id model.collection |> Maybe.map viewChanges

        _ ->
            Nothing


{-| On a wide screen the settings are in the rail.
-}
viewCorners : Model -> Route -> Html Msg
viewCorners model route =
    if route == Route.Clock then
        Html.text ""

    else
        let
            settings : Html Msg
            settings =
                if isWide model || route == Route.Settings then
                    Html.text ""

                else
                    Link.icon { label = "Settings", icon = Icon.gear, href = Route.toHref Route.Settings }
        in
        viewInCorners route
            (if isFirstOfTab route then
                Html.text ""

             else
                viewBack
            )
            [ viewScreenAction model route, settings ]


isFilterOpen : Model -> Bool
isFilterOpen { address } =
    Address.beside address == Just (SheetOfScreen Address.FilterSheet)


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
viewScreenAction { collection } route =
    case deletable collection route of
        Just _ ->
            Button.icon { label = "Delete", icon = Icon.delete, onPress = DeletePressed route }

        Nothing ->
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
                            { recommendations = Remembered.value model.recommendations
                            , changed = changedToday model
                            , filter = Maybe.withDefault Filter.init model.filterSheet.filter
                            , history = Maybe.withDefault History.none model.history
                            , collection = model.collection
                            , viewBriefing = \workout -> Briefing.viewBriefing model.links Html.h3 model.collection.exercises (todaysChanges model workout) workout model.briefing |> Html.map BriefingMsg
                            , viewStart = \workout -> Briefing.viewStart workout model.briefing |> Html.map BriefingMsg
                            , viewFilters =
                                \{ isOnlyAction } ->
                                    (if isOnlyAction then
                                        FilterSheet.viewWideButton

                                     else
                                        FilterSheet.viewButton
                                    )
                                        { isOpen = isFilterOpen model }
                                        model.filterSheet
                                        |> Html.map FilterMsg
                            , toMsg = TodayMsg
                            }
                            model.today
                    )
                |> Maybe.withDefault (Html.text "")

        Route.Workouts ->
            WorkoutList.view model.links
                { equipment = model.collection.equipment
                , filter = model.filterSheet.filter
                , workouts = model.listed
                , viewFilters = FilterSheet.viewButtonInRow { isOpen = isFilterOpen model } model.collection.equipment model.filterSheet |> Html.map FilterMsg
                , toMsg = WorkoutListMsg
                }
                model.workoutList

        Route.Workout id ->
            Collection.findWorkout id model.collection
                |> Maybe.map (\workout -> Briefing.view model.links model.collection.exercises (todaysChanges model workout) workout model.briefing |> Html.map BriefingMsg)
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

        Route.Blocks ->
            BlockList.view model.links (recommendedToday model) model.collection.blocks model.blockList |> Html.map BlockListMsg

        Route.Block id ->
            Collection.findBlock id model.collection
                |> Maybe.map (viewBlock model)
                |> Maybe.withDefault viewNotFound

        Route.Library ->
            Library.view model.links { entries = model.entries, isFilterOpen = isFilterOpen model } model.library |> Html.map LibraryMsg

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
    Today.recommended { recommendations = Remembered.value model.recommendations, changed = changedToday model } model.today


todaysChanges : Model -> Workout -> Briefing.TodaysChanges
todaysChanges model workout =
    { withAnotherWarmUp =
        if Maybe.map .id (recommendedToday model) == Just workout.id then
            WarmedUp.withAnother (\id -> Collection.findWorkout id model.collection)
                (WorkoutOfTheDay.warmUpsFor (Maybe.withDefault Filter.init model.filterSheet.filter) model.collection.blocks)
                workout

        else
            Nothing
    , removed =
        model.removedBlock
            |> Maybe.andThen
                (\{ number, name, undo } ->
                    if undo.from == workout.id then
                        Just { number = number, name = name }

                    else
                        Nothing
                )
    }


changedToday : Model -> Maybe Workout
changedToday { choices, collection } =
    choices |> Maybe.andThen Choices.changed |> Maybe.andThen (\id -> Collection.findWorkout id collection)


{-| What does not depend on the filter is kept apart, as you change the filter several times in a row.
-}
refreshRecommendations : Model -> Model
refreshRecommendations ({ date, choices, collection, filterSheet } as model) =
    let
        preparedFrom : PreparedFrom
        preparedFrom =
            { choices = Maybe.map Choices.forgetChanged choices, collection = collection }

        prepared : Remembered PreparedFrom (Maybe WorkoutOfTheDay.Prepared)
        prepared =
            Remembered.refresh prepare preparedFrom model.prepared
    in
    { model
        | prepared = prepared
        , recommendations =
            Remembered.refresh (recommend (Remembered.value prepared))
                { date = date, preparedFrom = preparedFrom, trained = trainedBefore model, filter = filterSheet.filter, favourites = filterSheet.favourites }
                model.recommendations
    }


trainedBefore : Model -> Maybe Trained
trainedBefore { date, collection, results } =
    Maybe.map2 (\day -> Steering.trainedBefore day (Collection.known collection).exercises) date results
        |> Maybe.andThen identity


prepare : PreparedFrom -> Maybe WorkoutOfTheDay.Prepared
prepare { choices, collection } =
    Maybe.map (Choices.among collection >> WorkoutOfTheDay.prepare) choices


recommend : Maybe WorkoutOfTheDay.Prepared -> RecommendedFrom -> List Workout
recommend prepared { date, trained, filter, favourites } =
    Maybe.map2 (\day -> WorkoutOfTheDay.fittingWithComposed day filter >> WorkoutOfTheDay.recommendations day trained favourites) date prepared
        |> Maybe.withDefault []


viewBlock : Model -> Block -> Html Msg
viewBlock ({ links, collection } as model) block =
    Blocks.viewBlock links
        { today = recommendedToday model
        , paired = List.filter (Block.arePaired block) collection.blocks
        , workouts = Collection.blockUsers block.id collection
        }
        block
        |> Html.map AddToTodayMsg


viewDeleteQuestion : Collection -> Route -> Maybe (Html Msg)
viewDeleteQuestion collection route =
    deletable collection route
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

        Route.Blocks ->
            Just Route.Workouts

        Route.Block _ ->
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
