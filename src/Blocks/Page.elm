module Blocks.Page exposing (viewBlock)

import Blocks.AddToToday as AddToToday
import Date exposing (Date)
import Exercises.SourcesView as SourcesView
import Exercises.VideoView as VideoView
import Exercises.ZonesView as ZonesView
import Html exposing (Html)
import Html.Attributes as Attr
import Library.Own as Own
import Preferences.Preference as Preference
import Preferences.PreferenceView as PreferenceView exposing (Choosing)
import Route exposing (Route)
import Timer.Format as Format
import Today.DayName as DayName
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Attempt as Attempt
import Workouts.Block as Block exposing (Block)
import Workouts.BlockResult as BlockResult
import Workouts.BlockView as BlockView
import Workouts.EarlierResults as EarlierResults exposing (EarlierResult)
import Workouts.Prescription as Prescription
import Workouts.Rounds as Rounds
import Workouts.Workout exposing (Workout)
import Workouts.WorkoutView as WorkoutView


viewPaired : Choosing msg -> List Block -> Html msg
viewPaired choosing =
    List.map
        (\block ->
            RowList.link { title = block.name, detail = Own.sayWhenOwn block (Block.describeWithNeeds block), href = Route.toHref (Route.Block block.id) }
                |> RowList.withAction (PreferenceView.viewInRow (PreferenceView.forSubject choosing (Preference.forBlock block.id) block.name))
        )
        >> RowList.view


viewResults : Date -> Block -> List EarlierResult -> Html msg
viewResults today block earlier =
    let
        best : Maybe EarlierResult
        best =
            EarlierResults.best (Attempt.start (always Nothing) [] block) earlier |> Maybe.map Tuple.second

        viewResult : EarlierResult -> Html msg
        viewResult each =
            RowList.plainWithTag
                (if Just each == best then
                    Just "Your best"

                 else
                    Nothing
                )
                { title = BlockResult.describe each.result, detail = describeAttempt today block each }
    in
    RowList.view (List.map viewResult earlier)


{-| When, and what was different from the block on this page.
-}
describeAttempt : Date -> Block -> EarlierResult -> String
describeAttempt today block { date, result, prescribed } =
    let
        difference : List String
        difference =
            if prescribed == Prescription.work block.prescription then
                []

            else if result.attempt.block.id == block.id then
                [ "prescribed differently then" ]

            else
                [ result.attempt.block.name ]
    in
    DayName.title today date :: difference ++ Attempt.changesInWords result.attempt |> String.join " · "


viewBlock :
    Links Route
    -> { today : Maybe Workout, paired : List Block, workouts : List Workout, choosing : Choosing msg, date : Maybe Date, earlier : List EarlierResult, toMsg : AddToToday.Msg -> msg }
    -> Block
    -> Html msg
viewBlock links { today, paired, workouts, choosing, date, earlier, toMsg } block =
    let
        viewScreen : Html msg -> List (Html msg) -> Html msg
        viewScreen =
            case today |> Maybe.andThen (\workout -> AddToToday.viewButton workout block) of
                Just button ->
                    Screen.viewWithActions [ Html.map toMsg button ]

                Nothing ->
                    Screen.view

        ( title, needsPlace ) =
            if Own.isOwn block.id then
                ( Screen.titleBelowActions block.name, Attr.class "" )

            else
                ( Screen.titleBesideActions block.name, Screen.besideActions )
    in
    viewScreen title
        [ Html.p [ Attr.class "-mt-3 text-center text-ink-soft", needsPlace ]
            (Format.timeNeeded (Format.totalSeconds block.prescription.format)
                :: Block.needs { prescriptions = [ block.prescription ], company = block.company }
                |> String.join " · "
                |> LinkedText.view links
            )
        , BlockView.view links (Rounds.view links (Rounds.toRows { toRoute = .id >> Route.Exercise, undo = Nothing, choosing = choosing }) (Prescription.overview block.prescription)) block
        , date |> Optional.view (\now -> Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.result) "Your results") (viewResults now block) earlier)
        , ZonesView.view links (Prescription.exercises block.prescription)
        , VideoView.view block
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.pairing) "Goes well with") (viewPaired choosing) paired
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts with this block") (WorkoutView.viewList choosing) workouts
        , SourcesView.view links block.sources
        ]
