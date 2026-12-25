module Workouts.Page exposing (Effect(..), Model, Msg, Place, attemptsOf, inBlock, init, update, viewBriefing, viewSheet)

import Dict exposing (Dict)
import Distinct
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format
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
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.BlockView as BlockView
import Workouts.Prescription exposing (Row)
import Workouts.Rounds as Rounds
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Workout)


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
    | ChangePressed
    | ChangingDone
    | StartPressed Workout (NonEmpty Attempt)


type Effect
    = NoEffect
    | OpenSheet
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

        ChangePressed ->
            ( model, OpenSheet )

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

        ( first, others ) =
            workout.blocks
    in
    ( plan 0 first, List.indexedMap (\index -> plan (index + 1)) others )


attemptsOf : List Exercise -> Workout -> Model -> NonEmpty Attempt
attemptsOf exercises workout =
    planBlocks exercises workout >> NonEmpty.map .attempt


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


viewBriefing : Links Route -> List Exercise -> Workout -> Model -> Html Msg
viewBriefing links exercises workout model =
    let
        planned : NonEmpty Planned
        planned =
            planBlocks exercises workout model
    in
    Screen.viewWithActions
        [ viewRatingBar links exercises (NonEmpty.map .attempt planned)
        , Button.primary { label = "Start workout", onPress = StartPressed workout (NonEmpty.map .attempt planned) }
        ]
        (Screen.titleBesideAction workout.name)
        [ viewTotalAndNeeds links workout
        , Html.div [ Attr.class "flex flex-col gap-5" ] (NonEmpty.toList planned |> List.map (viewBlock links workout))
        ]


viewTotalAndNeeds : Links Route -> Workout -> Html msg
viewTotalAndNeeds links workout =
    let
        total : List (Html msg)
        total =
            case workout.blocks of
                ( _, [] ) ->
                    []

                _ ->
                    [ Html.text ("Total " ++ Format.clockTime (Workout.totalSeconds workout)) ]

        equipment : List (Html msg)
        equipment =
            case Block.equipmentNames (Workout.sets workout) of
                [] ->
                    []

                needed ->
                    [ needed |> String.join ", " |> LinkedText.viewWord links (Word.definition Glossary.equipment) ]

        company : List (Html msg)
        company =
            case Workout.company workout of
                Solo ->
                    []

                WithPartner ->
                    [ LinkedText.viewWord links (Word.definition Glossary.company) (Block.companyName WithPartner) ]
    in
    case total ++ equipment ++ company of
        [] ->
            Html.text ""

        facts ->
            Html.p [ Attr.class "-mt-3 text-center text-detail text-ink-soft" ] (List.intersperse (Html.text " · ") facts)


{-| A block that is all of the workout often has the same name.
-}
viewBlock : Links Route -> Workout -> Planned -> Html Msg
viewBlock links workout ({ attempt } as planned) =
    let
        block : Block
        block =
            attempt.block

        rounds : Html Msg
        rounds =
            Rounds.viewWith (toRows planned) RowList.amountLinks (Attempt.overview attempt)
    in
    if block.name == workout.name then
        BlockView.view links rounds block

    else
        BlockView.viewNamed links rounds block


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


viewRatingBar : Links Route -> List Exercise -> NonEmpty Attempt -> Html Msg
viewRatingBar links exercises attempts =
    Html.div [ Attr.class "-mt-2 -mr-2 flex min-h-11 items-center justify-between gap-2" ]
        [ Html.p [ Attr.class "text-ink-soft" ] (NonEmpty.map Attempt.rating attempts |> viewRatings links)
        , if NonEmpty.toList attempts |> List.any canPick then
            Button.quiet { label = "Pick or change", onPress = ChangePressed }

          else if NonEmpty.toList attempts |> List.any (canChange exercises) then
            Button.quiet { label = "Change", onPress = ChangePressed }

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


viewSheet : Links Route -> List Exercise -> Workout -> Model -> Html Msg
viewSheet links exercises workout model =
    let
        planned : NonEmpty Planned
        planned =
            planBlocks exercises workout model
    in
    Sheet.view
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
                [ Html.text (Block.kindName attempt.block.kind ++ " · " ++ Format.describe attempt.block.prescription.format) ]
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
