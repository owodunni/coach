module Workouts.Page exposing (Effect(..), Model, Msg, Place, inBlock, init, update, view, viewBriefing, viewSheet, viewStart)

import Dict exposing (Dict)
import Distinct
import Exercises.Exercise exposing (Exercise)
import Exercises.Video as Video
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.RowList exposing (AmountLink)
import UI.Screen as Screen
import UI.Sheet as Sheet
import UI.VideoPlayer as VideoPlayer
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Attempt as Attempt exposing (Attempt, Change, Choices, Rating(..))
import Workouts.Block exposing (Block)
import Workouts.BlockView as BlockView
import Workouts.Prescription exposing (Row)
import Workouts.Rounds as Rounds
import Workouts.Set as Set
import Workouts.SourcesView as SourcesView
import Workouts.Workout exposing (Workout)
import Workouts.WorkoutView as WorkoutView


type alias Model =
    { picks : Dict Place Exercise
    , changes : Dict Place Change
    }


{-| The workout, the number of the block, and the ids of the exercises you choose for.
-}
type alias Place =
    ( String, Int, String )


{-| An attempt at one of the blocks, and where its picks and changes are kept.
-}
type alias Planned =
    { attempt : Attempt, toPlace : NonEmpty Exercise -> Place }


type Msg
    = OptionPicked Place (Maybe Exercise)
    | ChangeChosen Place (Maybe Change)
    | ChangeChosenOnExercisePage Place Change
    | ChangePressed Workout
    | ChangingDone
    | StartPressed Workout (NonEmpty Attempt)


type Effect
    = NoEffect
    | OpenSheet Workout
    | CloseSheet
    | LeaveExercise { workout : String }
    | StartClock Workout (NonEmpty Attempt)


init : Model
init =
    { picks = Dict.empty, changes = Dict.empty }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        OptionPicked place option ->
            ( { model | picks = Dict.update place (\_ -> option) model.picks }, NoEffect )

        ChangeChosen place change ->
            ( { model | changes = Dict.update place (\_ -> change) model.changes }, NoEffect )

        ChangeChosenOnExercisePage (( workout, _, _ ) as place) change ->
            ( { model | changes = Dict.insert place change model.changes }, LeaveExercise { workout = workout } )

        ChangePressed workout ->
            ( model, OpenSheet workout )

        ChangingDone ->
            ( model, CloseSheet )

        StartPressed workout attempts ->
            ( model, StartClock workout attempts )


planBlocks : List Exercise -> Workout -> Model -> NonEmpty Planned
planBlocks exercises workout { picks, changes } =
    let
        plan : Int -> Block -> Planned
        plan number block =
            let
                toPlace : NonEmpty Exercise -> Place
                toPlace options =
                    ( workout.id, number, NonEmpty.toList options |> List.map .id |> String.join " " )
            in
            { attempt =
                Attempt.start exercises
                    { option = \options -> Dict.get (toPlace options) picks
                    , change = \exercise -> Dict.get (toPlace ( exercise, [] )) changes
                    }
                    block
            , toPlace = toPlace
            }
    in
    NonEmpty.indexedMap plan workout.blocks


inBlock : List Exercise -> Int -> Workout -> Model -> Maybe { place : String, choices : List (Choices Msg), toRoute : Exercise -> Route }
inBlock exercises blockNumber workout model =
    planBlocks exercises workout model
        |> NonEmpty.toList
        |> List.drop blockNumber
        |> List.head
        |> Maybe.map
            (\({ attempt, toPlace } as planned) ->
                let
                    choose : Exercise -> Maybe Change -> Msg
                    choose exercise =
                        Maybe.map (ChangeChosenOnExercisePage (toPlace ( exercise, [] )))
                            >> Maybe.withDefault (ChangeChosen (toPlace ( exercise, [] )) Nothing)
                in
                { place = Distinct.by identity [ attempt.block.name, workout.name ] |> String.join ", "
                , choices = choicesOf exercises planned |> List.map (\choices -> { choices | choose = choose choices.exercise })
                , toRoute = toRoute planned
                }
            )


choicesOf : List Exercise -> Planned -> List (Choices Msg)
choicesOf exercises { attempt, toPlace } =
    Attempt.changeableExercises exercises attempt
        |> List.map
            (\( exercise, offered ) ->
                { exercise = exercise
                , offered = offered
                , chosen = Attempt.chosenFor exercise attempt.changes
                , choose = ChangeChosen (toPlace ( exercise, [] ))
                }
            )


toRoute : Planned -> Exercise -> Route
toRoute { toPlace } exercise =
    let
        ( workout, blockNumber, id ) =
            toPlace ( exercise, [] )
    in
    Route.WorkoutExercise { workout = workout, blockNumber = blockNumber, exercise = id }


view : Links Route -> List Exercise -> Workout -> Model -> Html Msg
view links exercises workout model =
    Screen.viewWithActions [ viewStart exercises workout model ]
        (Screen.titleBesideAction workout.name)
        [ Html.p [ Attr.class "-mt-3 text-center text-ink-soft" ] (WorkoutView.viewTimeAndNeeds links workout)
        , Screen.card (viewBriefing links Html.h2 exercises workout model)
        , workout.video |> Maybe.map (\video -> VideoPlayer.view { name = workout.name, address = Video.playerAddress video }) |> Maybe.withDefault (Html.text "")
        , SourcesView.view links workout.sources
        ]


{-| What you need to know and choose before the clock starts. Today has it in its card too.
-}
viewBriefing : Links Route -> BlockView.Heading Msg -> List Exercise -> Workout -> Model -> List (Html Msg)
viewBriefing links heading exercises workout model =
    let
        planned : NonEmpty Planned
        planned =
            planBlocks exercises workout model
    in
    [ viewRatingRow links exercises workout (NonEmpty.map .attempt planned)
    , planned
        |> NonEmpty.map (\each -> { block = each.attempt.block, rounds = Rounds.view (toRows each) (Attempt.overview each.attempt) })
        |> WorkoutView.viewBlocks links heading workout
    ]


viewStart : List Exercise -> Workout -> Model -> Html Msg
viewStart exercises workout model =
    Button.primary { label = "Start workout", onPress = StartPressed workout (planBlocks exercises workout model |> NonEmpty.map .attempt) }


toRows : Planned -> Row -> List (AmountLink Msg)
toRows ({ attempt, toPlace } as planned) row =
    let
        undoFor : Exercise -> Maybe { label : String, icon : Html Msg, onPress : Msg }
        undoFor prescribed =
            Attempt.chosenFor prescribed attempt.changes
                |> Maybe.map
                    (\_ ->
                        { label = "Do " ++ prescribed.name ++ " as prescribed"
                        , icon = Icon.undo
                        , onPress = ChangeChosen (toPlace ( prescribed, [] )) Nothing
                        }
                    )

        ( first, others ) =
            row.options
    in
    Rounds.toRows (toRoute planned) row
        |> List.map
            (\link ->
                { link
                    | action =
                        if List.isEmpty others then
                            undoFor (Maybe.withDefault first row.insteadOf)

                        else
                            Nothing
                }
            )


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
            [ viewRating links Scaled, Html.text " with your changes" ]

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
            planBlocks exercises workout model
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
viewChoices exercises ({ attempt, toPlace } as planned) =
    (Attempt.pickableOptions attempt.block
        |> List.map
            (\options ->
                viewChoice (Set.optionsName options)
                    ( "Decide later", List.map (\option -> ( option.name, option )) (NonEmpty.toList options) )
                    (Attempt.chosenFor options attempt.picks)
                    (OptionPicked (toPlace options))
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
