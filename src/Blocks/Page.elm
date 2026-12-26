module Blocks.Page exposing (viewBlock, viewList)

import Exercises.Video as Video
import Html exposing (Html)
import Html.Attributes as Attr
import Library.Own as Own
import Route exposing (Route)
import Timer.Format as Format
import UI.RowList as RowList
import UI.Screen as Screen
import UI.VideoPlayer as VideoPlayer
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block)
import Workouts.BlockView as BlockView
import Workouts.Prescription as Prescription
import Workouts.Rounds as Rounds
import Workouts.SourcesView as SourcesView
import Workouts.Workout as Workout exposing (Workout)


viewList : Links Route -> List Block -> Html msg
viewList links blocks =
    Screen.view (LinkedText.viewTitle links (Word.definition Glossary.block) "Blocks")
        (Block.kinds
            |> List.map
                (\kind ->
                    blocks
                        |> List.filter (\block -> block.kind == kind)
                        |> Screen.sectionUnlessEmpty (LinkedText.viewTitle links (WordFor.kind kind) (Block.kindName kind)) (viewRows Block.describeWork)
                )
        )


viewRows : (Block -> String) -> List Block -> Html msg
viewRows describe =
    List.map (\block -> { title = block.name, detail = Own.sayWhenOwn block (describe block), href = Route.toHref (Route.Block block.id) })
        >> RowList.links


viewBlock : Links Route -> { paired : List Block, workouts : List Workout } -> Block -> Html msg
viewBlock links { paired, workouts } block =
    Screen.view (Screen.titleBesideAction block.name)
        [ Html.p [ Attr.class "-mt-3 text-center text-ink-soft" ]
            (Format.timeNeeded (Format.totalSeconds block.prescription.format)
                :: Block.needs { sets = Prescription.allSets block.prescription, company = block.company }
                |> String.join " · "
                |> LinkedText.view links
            )
        , Screen.card [ BlockView.view links (Rounds.view (Rounds.toRows (.id >> Route.Exercise)) (Prescription.overview block.prescription)) block ]
        , block.video |> Maybe.map (\video -> VideoPlayer.view { name = block.name, address = Video.playerAddress video }) |> Maybe.withDefault (Html.text "")
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.pairing) "Goes well with") (viewRows Block.describeWithNeeds) paired
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts with this block") viewWorkouts workouts
        , SourcesView.view links block.sources
        ]


viewWorkouts : List Workout -> Html msg
viewWorkouts =
    List.map (\workout -> { title = workout.name, detail = Own.sayWhenOwn workout (Workout.describeWithNeeds workout), href = Route.toHref (Route.Workout workout.id) })
        >> RowList.links
