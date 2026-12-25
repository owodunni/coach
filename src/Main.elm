module Main exposing (Flags, Model, Msg, Sheet, main)

import Blocks.EditPage as BlockEditor
import Blocks.Page as Blocks
import Browser
import Browser.Dom as Dom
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
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Screen as Screen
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
import Workouts.Workout as Workout exposing (Workout)


type alias Model =
    { key : Nav.Key
    , startedAt : Route
    , route : Route
    , scrolledTo : Float
    , leftAt : List ( Route, Float )
    , isLeavingEditor : Bool
    , sheet : Sheet
    , downloaded : Collection
    , own : Maybe Own
    , collection : Collection
    , links : Links Route
    , workoutEditor : Maybe ( Route, WorkoutEditor.Model )
    , blockEditor : Maybe ( Route, BlockEditor.Model )
    , exerciseEditor : Maybe ( Route, ExerciseEditor.Model )
    , couldNotSave : Bool
    , date : Maybe Date
    , choices : Maybe Choices
    , history : Maybe History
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


{-| The address says whether a sheet is open. Closing one goes back in the history, which takes a moment.
Until then the sheet stays, so that a tap does not land on what is under it.
-}
type Sheet
    = NoSheet
    | SheetOpen Route.Sheet
    | SheetClosing Route.Sheet


type alias Flags =
    { look : { appearance : Maybe String, theme : Maybe String, platform : Maybe String }
    , saved : Value
    }


type Msg
    = LinkClicked Browser.UrlRequest
    | ScrolledTo Float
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

        ( model, showRoute ) =
            show (Route.fromUrl url)
                { key = key
                , startedAt = Route.fromUrl url
                , route = Route.Today
                , scrolledTo = 0
                , leftAt = []
                , isLeavingEditor = False
                , sheet = NoSheet
                , downloaded = library
                , own = saved.own
                , collection = withOwn saved.own library
                , links = Contents.links (wiki library)
                , workoutEditor = Nothing
                , blockEditor = Nothing
                , exerciseEditor = Nothing
                , couldNotSave = False
                , date = Nothing
                , choices = saved.choices
                , history = saved.history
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
        [ if Route.sheetOf url /= Nothing then
            -- As after a reload. There may be nothing to go back to when the sheet closes, so it does not open.
            Nav.replaceUrl key (Route.toHref (Route.fromUrl url))

          else
            showRoute
        , readDate
        ]
    )


withOwn : Maybe Own -> Collection -> Collection
withOwn own library =
    own
        |> Maybe.map (\found -> Collection.withOwn (Own.read (Collection.known library) found) library)
        |> Maybe.withDefault library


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
            ( { model | leftAt = ( model.route, model.scrolledTo ) :: model.leftAt }
            , if model.sheet == NoSheet then
                Nav.pushUrl model.key (Url.toString url)

              else
                -- Going back leads to the screen, not to its sheet.
                Nav.replaceUrl model.key (Url.toString url)
            )

        LinkClicked (Browser.External href) ->
            ( model, Nav.load href )

        ScrolledTo y ->
            ( { model | scrolledTo = y }, Cmd.none )

        UrlChanged url ->
            changeRoute (Route.fromUrl url)
                { model
                    | sheet =
                        case ( Route.sheetOf url, model.sheet ) of
                            ( Nothing, _ ) ->
                                NoSheet

                            -- Nav.back first reports the address it is leaving. That does not open the sheet again.
                            ( Just _, SheetClosing closing ) ->
                                SheetClosing closing

                            ( Just sheet, _ ) ->
                                SheetOpen sheet
                }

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
            ( model, Nav.pushUrl model.key (Route.toHref (Route.Workout workout.id)) )

        BriefingMsg briefingMsg ->
            let
                ( briefing, effect ) =
                    Briefing.update briefingMsg model.briefing
            in
            performBriefing effect { model | briefing = briefing }

        TodayMsg todayMsg ->
            ( { model | today = Today.update todayMsg model.today }, Cmd.none ) |> recordToday

        TimerMsg timerMsg ->
            let
                ( timer, effect ) =
                    Timer.update timerMsg model.timer
            in
            performTimer effect { model | timer = timer }

        LibraryMsg libraryMsg ->
            ( { model | library = Library.update libraryMsg model.library }, Cmd.none )

        ClockMsg clockMsg ->
            case model.clock |> Maybe.map (Clock.update clockMsg) of
                Just ( clock, effect ) ->
                    performClock effect { model | clock = Just clock } |> recordFinished model.clock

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
            ( { model | couldNotSave = True }, Cmd.none )

        SaveFailureClosed ->
            ( { model | couldNotSave = False }, Cmd.none )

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


{-| Going back can lead to something of your own that you deleted. Then it goes back once more.
-}
changeRoute : Route -> Model -> ( Model, Cmd Msg )
changeRoute route model =
    if route == model.route then
        -- Nav.back first reports the address it is leaving.
        show route model

    else
        let
            ( shown, cmd ) =
                show route (closeLeftEditor { model | scrolledTo = 0 })
        in
        if isDeleted route shown then
            ( shown, Nav.back model.key 1 )

        else
            ( shown, cmd ) |> scrollBack


{-| Every link puts the screen it leaves on top, so only going back finds its own screen there.
-}
scrollBack : ( Model, Cmd Msg ) -> ( Model, Cmd Msg )
scrollBack ( model, cmd ) =
    case model.leftAt of
        ( route, y ) :: before ->
            if route == model.route then
                ( { model | leftAt = before }
                , Cmd.batch [ cmd, Dom.setViewportOf screenId 0 y |> Task.attempt (\_ -> ScrolledTo y) ]
                )

            else
                ( model, cmd )

        [] ->
            ( model, cmd )


{-| Silent when nothing moved: a message just before a tap delays what the tap saves.
-}
scrolledFrom : Float -> Decoder Msg
scrolledFrom before =
    Decode.at [ "currentTarget", "scrollTop" ] Decode.float
        |> Decode.andThen
            (\y ->
                if y == before then
                    Decode.fail "It did not scroll."

                else
                    Decode.succeed (ScrolledTo y)
            )


screenId : String
screenId =
    "screen"


closeLeftEditor : Model -> Model
closeLeftEditor model =
    let
        close : Maybe ( Route, editor ) -> Maybe ( Route, editor )
        close editor =
            if Maybe.map Tuple.first editor == Just model.route then
                Nothing

            else
                editor
    in
    if model.isLeavingEditor then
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
            { model | workoutEditor = Collection.findWorkout id model.collection |> reopen WorkoutEditor.init model.workoutEditor }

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
    in
    performFilter effect
        { model
            | filterSheet = filterSheet
            , today =
                if filterSheet.filter == model.filterSheet.filter && filterSheet.favourites == model.filterSheet.favourites then
                    model.today

                else
                    Today.init
        }
        |> recordToday


{-| The clock's address means nothing without a clock, as after a reload. One that you
stopped stays until its address is gone, because Nav.back first reports the address it is leaving.
-}
show : Route -> Model -> ( Model, Cmd Msg )
show route before =
    let
        model : Model
        model =
            openEditor route before
    in
    if route /= Route.Clock then
        ( { model | route = route, stoppedClock = Nothing }, Cmd.none )

    else if model.clock == Nothing && model.stoppedClock == Nothing then
        ( { model | route = Route.Today }, Nav.replaceUrl model.key (Route.toHref Route.Today) )

    else
        ( { model | route = route }, Cmd.none )


startClock : Clock.Model -> Model -> ( Model, Cmd Msg )
startClock clock model =
    ( { model | clock = Just clock }, Nav.pushUrl model.key (Route.toHref Route.Clock) )


openSheet : Route.Sheet -> Model -> ( Model, Cmd Msg )
openSheet sheet model =
    ( model, Nav.pushUrl model.key (Route.toSheetHref sheet model.route) )


{-| A swipe says so several times, and must go back only once.
-}
closeSheet : Model -> ( Model, Cmd Msg )
closeSheet model =
    case model.sheet of
        SheetOpen sheet ->
            ( { model | sheet = SheetClosing sheet }, Nav.back model.key 1 )

        _ ->
            ( model, Cmd.none )


performFilter : FilterSheet.Effect -> Model -> ( Model, Cmd Msg )
performFilter effect model =
    case effect of
        FilterSheet.NoEffect ->
            ( model, Cmd.none )

        FilterSheet.OpenSheet ->
            openSheet Route.FilterSheet model

        FilterSheet.CloseSheet ->
            closeSheet model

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

        Briefing.OpenSheet ->
            openSheet Route.ChangeSheet model

        Briefing.CloseSheet ->
            closeSheet model

        Briefing.LeaveExercise { workout } ->
            if model.startedAt == model.route then
                replaceRoute (Route.Workout workout) model

            else
                ( model, Nav.back model.key 1 )

        Briefing.StartClock workout attempts ->
            startClock (Clock.runBlocks workout attempts) model


performWorkoutEditor : WorkoutEditor.Effect -> Model -> ( Model, Cmd Msg )
performWorkoutEditor effect model =
    case effect of
        WorkoutEditor.NoEffect ->
            ( model, Cmd.none )

        WorkoutEditor.Save workout ->
            saveOwn Own.saveWorkout Route.Workout workout model

        WorkoutEditor.Delete id ->
            deleteOwn Own.removeWorkout Route.Workout Route.Workouts id model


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
        , workoutEditor = model.workoutEditor |> Maybe.map (Tuple.mapSecond (\editor -> { editor | blocks = List.filterMap (\{ id } -> Collection.findBlock id collection) editor.blocks }))
    }


withoutExercise : String -> Model -> Model
withoutExercise id model =
    let
        unless : (editor -> Bool) -> ( Route, editor ) -> Maybe ( Route, editor )
        unless uses ( route, editor ) =
            if route /= model.route && uses editor then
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
            ( { left | own = Just own, couldNotSave = False } |> withCollection (withOwn (Just own) model.downloaded)
            , Cmd.batch [ Storage.saveOwn own, leave ]
            )
                |> recordToday

        _ ->
            ( model, Cmd.none )


{-| You open the editor from the page of what you edit, so that page is the one before it. Only when the app
started on one of the two, there may be nothing to go back to.
-}
leaveEditor : Change -> Model -> ( Model, Cmd Msg )
leaveEditor change ({ key, startedAt, route } as model) =
    case change of
        SavedAs page ->
            if startedAt /= route && isEditorOf page route then
                ( model, Nav.back key 1 )

            else
                replaceRoute page model

        Deleted { page, list } ->
            if startedAt /= route && startedAt /= page then
                ( model, Nav.back key 2 )

            else
                replaceRoute list model


replaceRoute : Route -> Model -> ( Model, Cmd Msg )
replaceRoute next model =
    ( if model.startedAt == model.route then
        { model | startedAt = next }

      else
        model
    , Nav.replaceUrl model.key (Route.toHref next)
    )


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
            ( model, Nav.back model.key 1 )

        Clock.Stop ->
            ( { model | clock = Nothing, stoppedClock = model.clock }, Nav.back model.key 1 )


view : Model -> Browser.Document Msg
view model =
    { title = "Coach"
    , body =
        [ viewBehindStatusBar model.route

        -- Keyed around what scrolls, so that every new screen starts at its top.
        , Keyed.node "div"
            [ Attr.class "flex min-h-0 flex-1 flex-col" ]
            [ ( Route.toHref model.route
              , Html.div
                    [ Attr.id screenId
                    , Attr.class "min-h-0 flex-1 scroll-pt-12 overflow-y-auto safe-area-sides"
                    , Events.on "pointerdown" (scrolledFrom model.scrolledTo)

                    -- Without a finger or a mouse, as with a keyboard or a screen reader.
                    , Events.on "scrollend" (scrolledFrom model.scrolledTo)
                    ]
                    [ Html.div
                        [ Attr.class "flex min-h-full flex-col"
                        , Attr.attribute "data-screen"
                            (if isFirstOfTab model.route then
                                "first"

                             else
                                "opened"
                            )
                        ]
                        [ viewCorners model, viewScreen model ]
                    ]
              )
            ]
        , case model.sheet of
            NoSheet ->
                Html.text ""

            SheetOpen sheet ->
                viewSheet sheet model

            SheetClosing sheet ->
                viewSheet sheet model
        , if model.route == Route.Clock then
            -- Stays in the page, because ios.ts measures it.
            Html.div [ Attr.id barId, Attr.hidden True ] []

          else
            Html.div [ Attr.id barId, Attr.class "material-bar" ]
                [ viewSaveFailure model.couldNotSave
                , Banner.view { onClose = NoticeClosed, onUpdate = UpdateAccepted } (noticeToShow model)
                , model.clock |> Maybe.map (Clock.viewBar >> Html.map ClockMsg) |> Maybe.withDefault (Html.text "")
                , viewTabs model.route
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


viewSheet : Route.Sheet -> Model -> Html Msg
viewSheet sheet model =
    case sheet of
        Route.FilterSheet ->
            viewFilterSheet model

        Route.ChangeSheet ->
            workoutToStart model
                |> Maybe.map (\workout -> Briefing.viewSheet model.links model.collection.exercises workout model.briefing |> Html.map BriefingMsg)
                |> Maybe.withDefault (Html.text "")


workoutToStart : Model -> Maybe Workout
workoutToStart model =
    case model.route of
        Route.Today ->
            recommendedToday model

        Route.Workout id ->
            Collection.findWorkout id model.collection

        _ ->
            Nothing


{-| Today and the list of workouts share one filter.
-}
viewFilterSheet : Model -> Html Msg
viewFilterSheet model =
    case model.route of
        Route.Today ->
            FilterSheet.viewSheet model.links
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

        Route.Workouts ->
            FilterSheet.viewSheet model.links
                { whenNotSet = Nothing
                , equipment = model.collection.equipment
                , found = List.length (WorkoutList.found model.filterSheet.filter model.collection.workouts model.workoutList)
                , show = \count -> "Show " ++ Workout.countName count
                }
                model.filterSheet
                |> Html.map FilterMsg

        _ ->
            Html.text ""


viewCorners : Model -> Html Msg
viewCorners ({ route, filterSheet, collection } as model) =
    if route == Route.Clock then
        Html.text ""

    else
        Html.header
            [ Attr.class "mx-auto w-full max-w-page toolbar"
            , Attr.class
                (if isOnHero route then
                    "text-on-hero"

                 else
                    "text-ink"
                )
            ]
            [ Html.div [ Attr.class "left-1 toolbar-group material-floating rounded-floating" ]
                [ if route == Route.Today || route == Route.Workouts then
                    FilterSheet.viewButton collection.equipment filterSheet |> Html.map FilterMsg

                  else if isFirstOfTab route then
                    Html.text ""

                  else
                    Button.icon { label = "Back", icon = Icon.back, onPress = BackPressed }
                ]
            , Html.div [ Attr.class "right-1 toolbar-group material-floating rounded-floating" ]
                [ viewScreenAction model
                , if route == Route.Settings then
                    Html.text ""

                  else
                    Link.icon { label = "Settings", icon = Icon.gear, href = Route.toHref Route.Settings }
                ]
            ]


viewScreenAction : Model -> Html Msg
viewScreenAction { route, collection, own } =
    let
        viewEdit : (String -> Collection -> Maybe a) -> (String -> Route) -> String -> Html Msg
        viewEdit find toEditor id =
            find id collection
                |> Maybe.map (\_ -> Link.icon { label = editLabel id, icon = Icon.edit, href = Route.toHref (toEditor id) })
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
            viewEdit Collection.findWorkout Route.EditWorkout id

        Route.Block id ->
            viewEdit Collection.findBlock Route.EditBlock id

        Route.Exercise id ->
            viewEdit Collection.findExercise Route.EditExercise id

        Route.WorkoutExercise { exercise } ->
            viewEdit Collection.findExercise Route.EditExercise exercise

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


viewScreen : Model -> Html Msg
viewScreen model =
    case model.route of
        Route.Today ->
            model.date
                |> Maybe.map
                    (\date ->
                        Today.view model.links
                            date
                            model.filterSheet
                            { workouts = workoutsForToday model
                            , history = Maybe.withDefault History.none model.history
                            , findWorkout = \id -> Collection.findWorkout id model.collection
                            , viewBriefing = \workout -> Briefing.viewBriefing model.links Html.h3 model.collection.exercises workout model.briefing |> List.map (Html.map BriefingMsg)
                            , viewStart = \workout -> Briefing.viewStart model.collection.exercises workout model.briefing |> Html.map BriefingMsg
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

        Route.EditWorkout id ->
            viewWorkoutEditor { title = editorTitle "workout" id, composed = [] } model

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
            [ model.clock, model.stoppedClock ]
                |> List.filterMap identity
                |> List.head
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
    model.date |> Maybe.andThen (\date -> Today.recommended date model.filterSheet (workoutsForToday model) model.today)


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
            |> Maybe.map (\( _, editor ) -> WorkoutEditor.view model.links options model.collection.blocks editor |> Html.map WorkoutEditorMsg)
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
            [ Screen.message [ Html.text "What you saved before cannot be read. Nothing is saved now, so that it is not lost. Start the app again." ] ]

    else
        Maybe.withDefault viewNotFound editor


viewSaveFailure : Bool -> Html Msg
viewSaveFailure couldNotSave =
    if couldNotSave then
        Html.div [ Attr.class "flex items-center justify-between gap-4 material-floating rounded-floating px-4", Attr.attribute "role" "alert" ]
            [ Html.text "Your phone could not save this. Is it full?"
            , Button.close { label = "Close", onPress = SaveFailureClosed }
            ]

    else
        Html.text ""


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


viewTabs : Route -> Html msg
viewTabs current =
    Html.nav [ Attr.class "tab-bar material-floating rounded-floating" ]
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
            [ Attr.class "rounded-tab tab"
            , Attr.class
                (if isCurrent then
                    "tab-chosen"

                 else
                    "text-ink-soft"
                )
            ]
            [ icon, Html.span [ Attr.class "tab-label text-tab" ] [ Html.text label ] ]
        ]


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
