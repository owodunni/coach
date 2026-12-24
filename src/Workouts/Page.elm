module Workouts.Page exposing (Changes, Effect(..), Model, Msg, Place, init, leave, update, viewBriefing, viewList)

import Dict exposing (Dict)
import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format
import UI.Button as Button
import UI.Choice as Choice
import UI.RowList as RowList
import UI.Screen as Screen
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Attempt as Attempt exposing (Attempt, Change, Rating(..))
import Workouts.Block as Block exposing (Block)
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription, Row)
import Workouts.Workout as Workout exposing (Company(..), Workout)


type alias Model =
    { changes : Changes
    , isChanging : Bool
    }


type alias Changes =
    Dict Place Change


type alias Place =
    ( String, Int, String )


{-| An attempt at one of the blocks, and where its changes are kept.
-}
type alias Planned =
    { attempt : Attempt, toPlace : Exercise -> Place }


type Msg
    = ChangeChosen Place (Maybe Change)
    | ChangePressed
    | ChangingDone
    | StartPressed Workout


type Effect
    = NoEffect
    | StartClock (NonEmpty Attempt)


init : Model
init =
    { changes = Dict.empty, isChanging = False }


{-| Your changes stay, but the sheet you chose them in closes.
-}
leave : Model -> Model
leave model =
    { model | isChanging = False }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        ChangeChosen place change ->
            ( { model | changes = Dict.update place (\_ -> change) model.changes }, NoEffect )

        ChangePressed ->
            ( { model | isChanging = True }, NoEffect )

        ChangingDone ->
            ( { model | isChanging = False }, NoEffect )

        StartPressed workout ->
            ( model, StartClock (startAttempts workout model.changes |> NonEmpty.map .attempt) )


startAttempts : Workout -> Changes -> NonEmpty Planned
startAttempts workout changes =
    let
        plan : Int -> Block -> Planned
        plan number block =
            { attempt = Attempt.start (\exercise -> Dict.get (placeOf workout number exercise) changes) block
            , toPlace = placeOf workout number
            }

        ( first, others ) =
            Workout.blocks workout
    in
    ( plan 0 first, List.indexedMap (\index -> plan (index + 1)) others )


placeOf : Workout -> Int -> Exercise -> Place
placeOf workout blockNumber exercise =
    ( workout.id, blockNumber, exercise.id )


viewList : Links Route -> List Workout -> Html msg
viewList links workouts =
    Screen.viewWithActions [ Button.link { label = "Import a workout", href = Route.toHref Route.Import } ]
        (LinkedText.viewWord links (Word.definition Glossary.workout) "Workouts")
        [ workouts
            |> List.map (\workout -> { title = workout.name, detail = String.join " · " (Workout.describe workout :: needs workout), href = Route.toHref (Route.Workout workout.id) })
            |> RowList.links
        ]


needs : Workout -> List String
needs workout =
    List.map Equipment.name (Workout.equipment workout)
        ++ (case workout.company of
                Solo ->
                    []

                WithPartner ->
                    [ "With a partner" ]
           )


viewBriefing : Links Route -> Workout -> Model -> Html Msg
viewBriefing links workout model =
    let
        planned : NonEmpty Planned
        planned =
            startAttempts workout model.changes
    in
    Screen.viewWithActions
        [ viewRatingBar links (NonEmpty.map .attempt planned)
        , Button.primary { label = "Start the clock", onPress = StartPressed workout }
        ]
        (Html.text workout.name)
        [ viewTotalAndNeeds links workout
        , Html.div [ Attr.class "flex flex-col gap-5" ] (NonEmpty.toList planned |> List.map (.attempt >> viewBlock links))
        , if model.isChanging then
            viewSheet links planned model.changes

          else
            Html.text ""
        ]


viewTotalAndNeeds : Links Route -> Workout -> Html msg
viewTotalAndNeeds links workout =
    let
        total : List (Html msg)
        total =
            case Workout.blocks workout of
                ( _, [] ) ->
                    []

                _ ->
                    [ Html.text ("Total " ++ Format.clockTime (Workout.totalSeconds workout)) ]

        equipment : List (Html msg)
        equipment =
            case Workout.equipment workout of
                [] ->
                    []

                needed ->
                    [ needed |> List.map Equipment.name |> String.join ", " |> LinkedText.viewWord links (Word.definition Glossary.equipment) ]

        company : List (Html msg)
        company =
            case workout.company of
                Solo ->
                    []

                WithPartner ->
                    [ LinkedText.viewWord links (Word.definition Glossary.company) "With a partner" ]
    in
    case total ++ equipment ++ company of
        [] ->
            Html.text ""

        facts ->
            Html.p [ Attr.class "-mt-3 text-center text-detail text-ink-soft" ] (List.intersperse (Html.text " · ") facts)


viewBlock : Links Route -> Attempt -> Html msg
viewBlock links attempt =
    let
        { kind, prescription } =
            attempt.block
    in
    Html.section [ Attr.class "flex flex-col gap-2" ]
        [ Html.div [ Attr.class "flex flex-col" ]
            [ Html.div [ Attr.class "flex flex-wrap items-center gap-x-2" ]
                [ Html.h2 [ Attr.class "text-section" ] [ LinkedText.viewWord links (WordFor.format prescription.format) (Format.describe prescription.format) ]
                , LinkedText.viewPill links (WordFor.kind kind) (Block.kindName kind)
                ]
            , Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links (Format.explain prescription.format))
            ]
        , viewRounds (Attempt.prescriptionWithChanges attempt)
        ]


viewRounds : Prescription -> Html msg
viewRounds prescription =
    Html.div [ Attr.class "flex flex-col gap-3" ]
        [ case Prescription.overview prescription of
            EveryRound rows ->
                viewRows rows

            RoundByRound rounds ->
                Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList rounds |> List.indexedMap viewNumberedRound)
        , if Prescription.startsOver prescription then
            Html.p [ Attr.class "text-ink-soft" ] [ Html.text "Then start over." ]

          else
            Html.text ""
        ]


viewNumberedRound : Int -> List Row -> Html msg
viewNumberedRound index rows =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-label" ] [ Html.text ("Round " ++ String.fromInt (index + 1)) ]
        , viewRows rows
        ]


viewRows : List Row -> Html msg
viewRows =
    List.map
        (\row ->
            { amount = row.amount
            , name = row.exercise.name
            , detail = Prescription.rowDetail row
            , href = Route.toHref (Route.Exercise row.exercise.id)
            }
        )
        >> RowList.amountLinks


viewRatingBar : Links Route -> NonEmpty Attempt -> Html Msg
viewRatingBar links attempts =
    Html.div [ Attr.class "-mt-2 -mr-2 flex min-h-11 items-center justify-between gap-2" ]
        [ Html.p [ Attr.class "text-ink-soft" ] (NonEmpty.map Attempt.rating attempts |> viewRatings links)
        , if NonEmpty.toList attempts |> List.any canChange then
            Button.text { label = "Change", onPress = ChangePressed }

          else
            Html.text ""
        ]


canChange : Attempt -> Bool
canChange { block } =
    not (List.isEmpty (Attempt.changeableExercises block))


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


viewSheet : Links Route -> NonEmpty Planned -> Changes -> Html Msg
viewSheet links planned changes =
    Sheet.view { title = "Change an exercise", corner = Html.text "", onClose = ChangingDone }
        ((case planned of
            ( only, [] ) ->
                explainRating links (Attempt.rating only.attempt) :: viewChoices only changes

            several ->
                NonEmpty.toList several
                    |> List.filter (.attempt >> canChange)
                    |> List.map (\block -> viewChoicesOfBlock links block changes)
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


viewChoicesOfBlock : Links Route -> Planned -> Changes -> Html Msg
viewChoicesOfBlock links ({ attempt } as planned) changes =
    Html.section [ Attr.class "flex flex-col gap-3" ]
        (Html.div [ Attr.class "flex items-baseline justify-between gap-2" ]
            [ Html.h3 [ Attr.class "text-subsection" ]
                [ Html.text (Block.kindName attempt.block.kind ++ " · " ++ Format.describe attempt.block.prescription.format) ]
            , viewRating links (Attempt.rating attempt)
            ]
            :: viewChoices planned changes
        )


viewChoices : Planned -> Changes -> List (Html Msg)
viewChoices { attempt, toPlace } chosen =
    Attempt.changeableExercises attempt.block
        |> List.map (\( exercise, options ) -> viewChoice (toPlace exercise) exercise options chosen)


viewChoice : Place -> Exercise -> List Change -> Changes -> Html Msg
viewChoice place exercise options chosen =
    Choice.view
        { title = Html.text exercise.name
        , options =
            (( "As prescribed", Nothing ) :: List.map (\change -> ( Attempt.changeName change, Just change )) options)
                |> List.map (\( label, change ) -> { label = label, chosen = Dict.get place chosen == change, onPress = ChangeChosen place change })
        }
