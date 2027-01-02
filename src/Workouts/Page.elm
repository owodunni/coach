module Workouts.Page exposing (Effect(..), Model, Msg, Place, TodaysChanges, inBlock, init, movePicks, update, view, viewBriefing, viewSheet, viewStart)

import Date exposing (Date)
import Distinct
import Exercises.Exercise exposing (Exercise)
import Exercises.SourcesView as SourcesView
import Exercises.VideoView as VideoView
import Exercises.ZonesView as ZonesView
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Keyed as Keyed
import Id exposing (BlockId, ExerciseId, WorkoutId)
import Library.Own as Own
import NonEmpty exposing (NonEmpty)
import Preferences.Preference exposing (Choosable, Preference, Preferences)
import Route exposing (Route)
import Today.DayName as DayName
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.RowList as RowList exposing (AmountLink)
import UI.Screen as Screen
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Attempt as Attempt exposing (Attempt, Change, Choices, Rating(..))
import Workouts.Block as Block exposing (Block)
import Workouts.BlockView as BlockView
import Workouts.EarlierResults as EarlierResults exposing (Compared(..), EarlierResults, LookBack(..))
import Workouts.Prescription as Prescription exposing (Row)
import Workouts.Remix as Remix
import Workouts.Rounds as Rounds
import Workouts.Score as Score
import Workouts.Set as Set exposing (Possible)
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId
import Workouts.WorkoutView as WorkoutView


{-| The blocks beside the main ones start folded, so that you first see what the workout is about.
-}
type alias Model =
    { picks : List ( Place, Exercise ), unfolded : List BlockId }


{-| The number is that of the block, and the options are those you pick from.
-}
type alias Place =
    { workout : WorkoutId, number : Int, options : NonEmpty ExerciseId }


type alias Planned =
    { attempt : Attempt, workout : Workout, number : Int }


type Msg
    = OptionPicked Workout Int (NonEmpty Exercise) (Maybe Exercise)
    | ChangeChosen Workout Int Exercise (Maybe Change)
    | ChangeChosenOnExercisePage Workout Int Exercise (Maybe Change)
    | ChangePressed Workout
    | ChangingDone
    | RemovePressed Workout Int
    | AddWarmUpPressed
    | AnotherWarmUpPressed Workout Workout
    | PreferencePressed Choosable Preference
    | BlockToggled BlockId
    | StartPressed Workout (NonEmpty Attempt)


type Effect
    = NoEffect
    | OpenSheet Workout
    | CloseSheet
    | SaveChanges Workout Workout.Changes
    | SaveChangesAndLeaveExercise Workout Workout.Changes
    | RemoveBlock Workout Int
    | ChooseWarmUp
    | ReplaceWith Workout Workout
    | TogglePreference Choosable Preference
    | StartClock Workout (NonEmpty Attempt)


{-| What Main knows of the blocks: this workout with another warm-up, and whether you changed today's workout and it
has no warm-up.
-}
type alias TodaysChanges =
    { withAnotherWarmUp : Maybe Workout, missesWarmUp : Bool }


init : Model
init =
    { picks = [], unfolded = [] }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        OptionPicked workout number options option ->
            ( { model | picks = pick (toPlace workout number options) option model.picks }
            , SaveChanges workout (Remix.withoutChangesToOtherOptions number options option (Workout.changes workout))
            )

        ChangeChosen workout number exercise change ->
            ( model, SaveChanges workout (Remix.set number exercise change (Workout.changes workout)) )

        ChangeChosenOnExercisePage workout number exercise change ->
            ( model, SaveChangesAndLeaveExercise workout (Remix.set number exercise change (Workout.changes workout)) )

        ChangePressed workout ->
            ( model, OpenSheet workout )

        ChangingDone ->
            ( model, CloseSheet )

        RemovePressed workout number ->
            ( model, RemoveBlock workout number )

        AddWarmUpPressed ->
            ( model, ChooseWarmUp )

        AnotherWarmUpPressed workout next ->
            ( { model | unfolded = (Tuple.first next.blocks).id :: model.unfolded }, ReplaceWith workout next )

        BlockToggled id ->
            ( { model | unfolded = Distinct.toggle id model.unfolded }, NoEffect )

        PreferencePressed choosable preference ->
            ( model, TogglePreference choosable preference )

        StartPressed workout attempts ->
            ( model, StartClock workout attempts )


toPlace : Workout -> Int -> NonEmpty Exercise -> Place
toPlace workout number options =
    { workout = workout.id, number = number, options = NonEmpty.map .id options }


pick : Place -> Maybe Exercise -> List ( Place, Exercise ) -> List ( Place, Exercise )
pick place picked picks =
    List.filterMap identity [ Maybe.map (Tuple.pair place) picked ] ++ List.filter (Tuple.first >> (/=) place) picks


{-| A remix keeps what you picked in its original, and the other way round.
-}
movePicks : { from : WorkoutId, to : WorkoutId, renumber : Int -> Maybe Int } -> Model -> Model
movePicks { from, to, renumber } model =
    let
        ( moving, others ) =
            List.partition (\( { workout }, _ ) -> workout == from) model.picks
    in
    { model
        | picks =
            List.foldl
                (\( place, picked ) picks ->
                    renumber place.number
                        |> Maybe.map (\number -> pick { place | workout = to, number = number } (Just picked) picks)
                        |> Maybe.withDefault picks
                )
                (if from == to then
                    others

                 else
                    model.picks
                )
                moving
    }


planBlocks : Workout -> Model -> NonEmpty Planned
planBlocks workout { picks } =
    let
        plan : Int -> Block -> Planned
        plan number block =
            { attempt = Attempt.start (\options -> Attempt.chosenFor (toPlace workout number options) picks) (Workout.changesIn number workout) block
            , workout = workout
            , number = number
            }
    in
    NonEmpty.indexedMap plan workout.blocks


inBlock : (Msg -> msg) -> List Exercise -> Int -> Workout -> Model -> Maybe { place : String, choices : List (Choices msg), toRoute : Exercise -> Route }
inBlock toMsg exercises blockNumber workout model =
    planBlocks workout model
        |> NonEmpty.toList
        |> List.drop blockNumber
        |> List.head
        |> Maybe.map
            (\({ attempt } as planned) ->
                { place = Distinct.by identity [ attempt.block.name, workout.name ] |> String.join ", "
                , choices =
                    choicesOf exercises planned
                        |> List.map
                            (\{ exercise, offered, chosen } ->
                                { exercise = exercise, offered = offered, chosen = chosen, choose = ChangeChosenOnExercisePage workout blockNumber exercise >> toMsg }
                            )
                , toRoute = toRoute planned
                }
            )


choicesOf : List Exercise -> Planned -> List (Choices Msg)
choicesOf exercises { attempt, workout, number } =
    Attempt.changeableExercises exercises attempt
        |> List.map
            (\( exercise, offered ) ->
                { exercise = exercise
                , offered = offered
                , chosen = Attempt.chosenFor exercise attempt.changes
                , choose = ChangeChosen workout number exercise
                }
            )


toRoute : Planned -> Exercise -> Route
toRoute { workout, number } exercise =
    Route.WorkoutExercise { workout = workout.id, blockNumber = number, exercise = exercise.id }


view : Links Route -> { exercises : List Exercise, preferences : Preferences, today : Maybe Date, earlier : EarlierResults, possible : Possible } -> TodaysChanges -> Workout -> Model -> Html Msg
view links known changes workout model =
    let
        ( title, summaryPlace ) =
            if Own.isOwn (WorkoutId.asSaved workout.id) then
                ( Screen.titleBelowActions workout.name, Attr.class "" )

            else
                ( Screen.titleBesideActions workout.name, Screen.besideActions )
    in
    Screen.viewWithActions [ viewStart workout model ]
        title
        [ WorkoutView.viewSummary links [ Attr.class "-mt-3 text-center text-ink-soft", summaryPlace ] known.possible workout
        , viewBriefing links Html.h2 known changes workout model
        , planBlocks workout model
            |> NonEmpty.toList
            |> List.map .attempt
            |> List.filter (.block >> Block.isMain)
            |> List.concatMap (Attempt.prescriptionToDo >> Prescription.exercises)
            |> ZonesView.view links
        , VideoView.view workout
        , SourcesView.view links (Workout.allSources workout)
        ]


{-| What you need to know and choose before the clock starts. Today has it too.
-}
viewBriefing : Links Route -> BlockView.Heading Msg -> { known | exercises : List Exercise, preferences : Preferences, today : Maybe Date, earlier : EarlierResults } -> TodaysChanges -> Workout -> Model -> Html Msg
viewBriefing links heading { exercises, preferences, today, earlier } { withAnotherWarmUp, missesWarmUp } workout model =
    let
        planned : NonEmpty Planned
        planned =
            planBlocks workout model

        viewPlanned : Planned -> Html Msg
        viewPlanned each =
            BlockView.viewInWorkout links
                { heading = heading
                , fold = foldOf each.attempt model
                , onAnother =
                    if each.number == 0 then
                        withAnotherWarmUp |> Maybe.map (AnotherWarmUpPressed workout)

                    else
                        Nothing
                , lookBack = Maybe.map2 (viewLookBack links) today (EarlierResults.lookBack each.attempt earlier) |> Maybe.withDefault (Html.text "")
                , onRemove = Remix.removeBlock each.number workout |> Maybe.map (\_ -> RemovePressed workout each.number)
                }
                (Rounds.view links (toRows preferences each) (Attempt.overview each.attempt))
                each.attempt.block

        cards : List ( String, Html Msg )
        cards =
            NonEmpty.toList planned |> List.map (\each -> ( String.fromInt each.number, viewPlanned each ))

        addWarmUp : List ( String, Html Msg )
        addWarmUp =
            if missesWarmUp then
                [ ( "add a warm-up", viewAddWarmUp ) ]

            else
                []
    in
    Keyed.node "div"
        [ Attr.class "flex flex-col gap-2" ]
        (( "ratings", viewRatingRow links exercises workout (NonEmpty.map .attempt planned) ) :: addWarmUp ++ cards)


viewLookBack : Links Route -> Date -> LookBack -> Html msg
viewLookBack links today found =
    case found of
        Best ( compared, { date, result } ) ->
            BlockView.viewLabelled links (Word.definition Glossary.result) "Your best" (String.join ", " [ Score.describe result.score, describeCompared compared, DayName.inText today date ])

        LastDone date ->
            BlockView.viewLabelled links (Word.definition Glossary.result) "Last done" (DayName.inText today date)


describeCompared : Compared -> String
describeCompared compared =
    case compared of
        AsPrescribed ->
            Attempt.ratingName Rx

        WithTheseChanges ->
            "with these changes"

        WithOtherChanges ->
            Attempt.ratingName Scaled


{-| One with your changes stays open, so that you see them and can take them back in one tap.
-}
foldOf : Attempt -> Model -> BlockView.Fold Msg
foldOf { block, changes } { unfolded } =
    if Block.isMain block || not (List.isEmpty changes) then
        BlockView.AlwaysUnfolded

    else if List.member block.id unfolded then
        BlockView.Unfolded (BlockToggled block.id)

    else
        BlockView.Folded (BlockToggled block.id)


viewAddWarmUp : Html Msg
viewAddWarmUp =
    Html.div [ Attr.class "ignores-double-tap" ]
        [ RowList.addingButton { title = "Add a warm-up", detail = "Before the rest of the workout", onPress = AddWarmUpPressed } ]


viewStart : Workout -> Model -> Html Msg
viewStart workout model =
    Button.primary { label = "Start workout", onPress = StartPressed workout (planBlocks workout model |> NonEmpty.map .attempt) }


toRows : Preferences -> Planned -> Row -> List (AmountLink Msg)
toRows preferences ({ attempt, workout, number } as planned) row =
    let
        undoFor : Exercise -> Maybe (Html Msg)
        undoFor prescribed =
            Attempt.chosenFor prescribed attempt.changes
                |> Maybe.map
                    (\_ ->
                        Button.icon
                            { label = "Do " ++ prescribed.name ++ " as prescribed"
                            , icon = Icon.undo
                            , onPress = ChangeChosen workout number prescribed Nothing
                            }
                    )

        ( first, others ) =
            row.options
    in
    Rounds.toRows
        { toRoute = toRoute planned
        , undo =
            if List.isEmpty others then
                undoFor (Maybe.withDefault first row.insteadOf)

            else
                Nothing
        , choosing = { preferences = preferences, onToggle = PreferencePressed }
        }
        row


viewRatingRow : Links Route -> List Exercise -> Workout -> NonEmpty Attempt -> Html Msg
viewRatingRow links exercises workout attempts =
    Html.div [ Attr.class "-my-2 -mr-2 flex min-h-11 items-center justify-between gap-2" ]
        [ Html.p [ Attr.class "text-ink-soft" ] (NonEmpty.map Attempt.rating attempts |> viewRatings links)
        , if NonEmpty.toList attempts |> List.any canPick then
            Button.quiet { label = "Pick or change", onPress = ChangePressed workout }

          else if NonEmpty.toList attempts |> List.any (canChange exercises) then
            Button.quiet { label = "Change", onPress = ChangePressed workout }

          else
            Html.text ""
        ]


canPick : Attempt -> Bool
canPick { block } =
    not (List.isEmpty (Attempt.pickableOptions block))


canChange : List Exercise -> Attempt -> Bool
canChange exercises attempt =
    not (List.isEmpty (Attempt.changeableExercises exercises attempt))


{-| A rating is said of a block, so several blocks are counted, not rated together.
-}
viewRatings : Links Route -> NonEmpty Rating -> List (Html msg)
viewRatings links ratings =
    case ratings of
        ( Rx, [] ) ->
            [ viewRating links Rx, Html.text " as prescribed" ]

        ( Scaled, [] ) ->
            [ viewRating links Scaled, Html.text " with changes" ]

        ( first, others ) ->
            let
                count : Int
                count =
                    1 + List.length others
            in
            case List.length (List.filter ((==) Scaled) (first :: others)) of
                0 ->
                    [ Html.text ("All " ++ String.fromInt count ++ " blocks "), viewRating links Rx ]

                scaled ->
                    [ Html.text (String.fromInt scaled ++ " of " ++ String.fromInt count ++ " blocks "), viewRatingAs "scaled" links Scaled ]


viewRating : Links Route -> Rating -> Html msg
viewRating links rating =
    viewRatingAs (Attempt.ratingName rating) links rating


viewRatingAs : String -> Links Route -> Rating -> Html msg
viewRatingAs shownAs links rating =
    Html.strong [ Attr.class "text-ink" ] [ LinkedText.viewWord links (definitionOf rating) shownAs ]


definitionOf : Rating -> Word.Definition
definitionOf rating =
    case rating of
        Rx ->
            Word.definition Glossary.rx

        Scaled ->
            Word.definition Glossary.scaled


viewSheet : Sheet.Place -> Links Route -> List Exercise -> Workout -> Model -> Html Msg
viewSheet place links exercises workout model =
    let
        planned : NonEmpty Planned
        planned =
            planBlocks workout model
    in
    Sheet.view place
        { title =
            if NonEmpty.toList planned |> List.any (.attempt >> canPick) then
                "Pick or change an exercise"

            else
                "Change an exercise"
        , corner = Html.text ""
        , action = Button.primary { label = "Done", onPress = ChangingDone }
        , onClose = ChangingDone
        }
        (case planned of
            ( only, [] ) ->
                explainRating links (Attempt.rating only.attempt) :: viewChoices exercises only

            several ->
                NonEmpty.toList several
                    |> List.filter (\{ attempt } -> canPick attempt || canChange exercises attempt)
                    |> List.map (viewChoicesOfBlock links exercises)
        )


explainRating : Links Route -> Rating -> Html msg
explainRating links rating =
    let
        { title, summary } =
            definitionOf rating
    in
    Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links (title ++ ". " ++ summary))


viewChoicesOfBlock : Links Route -> List Exercise -> Planned -> Html Msg
viewChoicesOfBlock links exercises ({ attempt } as planned) =
    Html.section [ Attr.class "flex flex-col gap-3" ]
        (Html.div [ Attr.class "flex items-baseline justify-between gap-2" ]
            [ Html.h3 [ Attr.class "text-subsection" ]
                [ Html.text attempt.block.name ]
            , viewRating links (Attempt.rating attempt)
            ]
            :: viewChoices exercises planned
        )


viewChoices : List Exercise -> Planned -> List (Html Msg)
viewChoices exercises ({ attempt, workout, number } as planned) =
    (Attempt.pickableOptions attempt.block
        |> List.map
            (\options ->
                viewChoice (Set.optionsName options)
                    ( "Decide later", List.map (\option -> ( option.name, option )) (NonEmpty.toList options) )
                    (Attempt.chosenFor options attempt.picks)
                    (OptionPicked workout number options)
            )
    )
        ++ (choicesOf exercises planned
                |> List.map
                    (\{ exercise, offered, chosen, choose } ->
                        viewChoice exercise.name
                            ( "As prescribed", List.map (\change -> ( Attempt.changeName change, change )) offered )
                            chosen
                            choose
                    )
           )


viewChoice : String -> ( String, List ( String, choice ) ) -> Maybe choice -> (Maybe choice -> Msg) -> Html Msg
viewChoice title ( unchosen, offered ) chosen onChoose =
    Choice.view
        { title = Html.text title
        , options =
            (( unchosen, Nothing ) :: List.map (Tuple.mapSecond Just) offered)
                |> List.map (\( label, choice ) -> { label = label, chosen = chosen == choice, onPress = onChoose choice })
        }
