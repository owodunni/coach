module Blocks.Page exposing (viewBlock)

import Blocks.AddToToday as AddToToday
import Exercises.SourcesView as SourcesView
import Exercises.VideoView as VideoView
import Exercises.ZonesView as ZonesView
import Html exposing (Html)
import Html.Attributes as Attr
import Library.Own as Own
import Route exposing (Route)
import Timer.Format as Format
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Block)
import Workouts.BlockView as BlockView
import Workouts.Prescription as Prescription
import Workouts.Rounds as Rounds
import Workouts.Workout exposing (Workout)
import Workouts.WorkoutView as WorkoutView


viewPaired : List Block -> Html msg
viewPaired =
    List.map (\block -> { title = block.name, detail = Own.sayWhenOwn block (Block.describeWithNeeds block), href = Route.toHref (Route.Block block.id) })
        >> RowList.links


viewBlock : Links Route -> { today : Maybe Workout, paired : List Block, workouts : List Workout } -> Block -> Html AddToToday.Msg
viewBlock links { today, paired, workouts } block =
    let
        viewScreen : Html AddToToday.Msg -> List (Html AddToToday.Msg) -> Html AddToToday.Msg
        viewScreen =
            case today |> Maybe.map (\workout -> AddToToday.viewButton workout block) |> Maybe.withDefault [] of
                [] ->
                    Screen.view

                actions ->
                    Screen.viewWithActions actions
    in
    viewScreen (Screen.titleBesideAction block.name)
        [ Html.p [ Attr.class "-mt-3 text-center text-ink-soft" ]
            (Format.timeNeeded (Format.totalSeconds block.prescription.format)
                :: Block.needs { sets = Prescription.allSets block.prescription, company = block.company }
                |> String.join " · "
                |> LinkedText.view links
            )
        , BlockView.view links (Rounds.view (Rounds.toRows (.id >> Route.Exercise)) (Prescription.overview block.prescription)) block
        , ZonesView.view links (Prescription.exercises block.prescription)
        , VideoView.view block
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.pairing) "Goes well with") viewPaired paired
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts with this block") WorkoutView.viewList workouts
        , SourcesView.view links block.sources
        ]
