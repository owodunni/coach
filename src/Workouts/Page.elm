module Workouts.Page exposing (Effect(..), Model, Msg, Place, init, update, viewBriefing, viewSheet)

import Dict exposing (Dict)
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Library.EditLink as EditLink
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format
import UI.Button as Button
import UI.Choice as Choice
import UI.Screen as Screen
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Attempt as Attempt exposing (Attempt, Change, Rating(..))
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.BlockView as BlockView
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
    | ChangePressed
    | ChangingDone
    | StartPressed Workout


type Effect
    = NoEffect
    | OpenSheet
    | CloseSheet
    | StartClock (NonEmpty Attempt)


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

        ChangePressed ->
            ( model, OpenSheet )

        ChangingDone ->
            ( model, CloseSheet )

        StartPressed workout ->
            ( model, StartClock (planBlocks workout model |> NonEmpty.map .attempt) )


planBlocks : Workout -> Model -> NonEmpty Planned
planBlocks workout { picks, changes } =
    let
        plan : Int -> Block -> Planned
        plan number block =
            let
                toPlace : NonEmpty Exercise -> Place
                toPlace exercises =
                    ( workout.id, number, NonEmpty.toList exercises |> List.map .id |> String.join " " )
            in
            { attempt =
                Attempt.start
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


viewBriefing : Links Route -> Workout -> Model -> Html Msg
viewBriefing links workout model =
    let
        planned : NonEmpty Planned
        planned =
            planBlocks workout model
    in
    Screen.viewWithActions
        [ viewRatingBar links (NonEmpty.map .attempt planned)
        , Button.primary { label = "Start the clock", onPress = StartPressed workout }
        ]
        (Html.text workout.name)
        [ viewTotalAndNeeds links workout
        , Html.div [ Attr.class "flex flex-col gap-5" ] (NonEmpty.toList planned |> List.map (.attempt >> viewBlock links workout))
        , EditLink.view workout Route.EditWorkout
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
viewBlock : Links Route -> Workout -> Attempt -> Html msg
viewBlock links workout attempt =
    let
        block : Block
        block =
            attempt.block

        withChanges : Block
        withChanges =
            { block | prescription = Attempt.prescriptionWithChanges attempt }
    in
    if block.name == workout.name then
        BlockView.view links withChanges

    else
        BlockView.viewNamed links withChanges


viewRatingBar : Links Route -> NonEmpty Attempt -> Html Msg
viewRatingBar links attempts =
    Html.div [ Attr.class "-mt-2 -mr-2 flex min-h-11 items-center justify-between gap-2" ]
        [ Html.p [ Attr.class "text-ink-soft" ] (NonEmpty.map Attempt.rating attempts |> viewRatings links)
        , if NonEmpty.toList attempts |> List.any canPick then
            Button.quiet { label = "Choose or change", onPress = ChangePressed }

          else if NonEmpty.toList attempts |> List.any canChange then
            Button.quiet { label = "Change", onPress = ChangePressed }

          else
            Html.text ""
        ]


canPick : Attempt -> Bool
canPick { block } =
    not (List.isEmpty (Attempt.toPickFrom block))


canChange : Attempt -> Bool
canChange attempt =
    not (List.isEmpty (Attempt.changeableExercises attempt))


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


viewSheet : Links Route -> Workout -> Model -> Html Msg
viewSheet links workout model =
    let
        planned : NonEmpty Planned
        planned =
            planBlocks workout model
    in
    Sheet.view
        { title =
            if NonEmpty.toList planned |> List.any (.attempt >> canPick) then
                "Choose or change an exercise"

            else
                "Change an exercise"
        , corner = Html.text ""
        , onClose = ChangingDone
        }
        ((case planned of
            ( only, [] ) ->
                explainRating links (Attempt.rating only.attempt) :: viewChoices only

            several ->
                NonEmpty.toList several
                    |> List.filter (\{ attempt } -> canPick attempt || canChange attempt)
                    |> List.map (viewChoicesOfBlock links)
         )
            ++ [ Button.primary { label = "Done", onPress = ChangingDone } ]
        )


explainRating : Links Route -> Rating -> Html msg
explainRating links rating =
    let
        { title, summary } =
            definitionOf rating
    in
    Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links (title ++ ". " ++ summary))


viewChoicesOfBlock : Links Route -> Planned -> Html Msg
viewChoicesOfBlock links ({ attempt } as planned) =
    Html.section [ Attr.class "flex flex-col gap-3" ]
        (Html.div [ Attr.class "flex items-baseline justify-between gap-2" ]
            [ Html.h3 [ Attr.class "text-subsection" ]
                [ Html.text (Block.kindName attempt.block.kind ++ " · " ++ Format.describe attempt.block.prescription.format) ]
            , viewRating links (Attempt.rating attempt)
            ]
            :: viewChoices planned
        )


viewChoices : Planned -> List (Html Msg)
viewChoices { attempt, toPlace } =
    (Attempt.toPickFrom attempt.block |> List.map (\options -> viewOptions (toPlace options) options attempt.picks))
        ++ (Attempt.changeableExercises attempt |> List.map (\( exercise, offered ) -> viewChanges (toPlace ( exercise, [] )) exercise offered attempt.changes))


viewOptions : Place -> NonEmpty Exercise -> List ( NonEmpty Exercise, Exercise ) -> Html Msg
viewOptions place options picks =
    let
        picked : Maybe Exercise
        picked =
            chosenFor options picks
    in
    Choice.view
        { title = Html.text (Set.optionsName options)
        , options =
            ( "Decide later", Nothing )
                :: (NonEmpty.toList options |> List.map (\option -> ( option.name, Just option )))
                |> List.map (\( label, option ) -> { label = label, chosen = picked == option, onPress = OptionPicked place option })
        }


viewChanges : Place -> Exercise -> List Change -> List ( Exercise, Change ) -> Html Msg
viewChanges place exercise offered changes =
    let
        chosen : Maybe Change
        chosen =
            chosenFor exercise changes
    in
    Choice.view
        { title = Html.text exercise.name
        , options =
            (( "As prescribed", Nothing ) :: List.map (\change -> ( Attempt.changeName change, Just change )) offered)
                |> List.map (\( label, change ) -> { label = label, chosen = chosen == change, onPress = ChangeChosen place change })
        }


chosenFor : what -> List ( what, choice ) -> Maybe choice
chosenFor what =
    List.filter (Tuple.first >> (==) what) >> List.head >> Maybe.map Tuple.second
