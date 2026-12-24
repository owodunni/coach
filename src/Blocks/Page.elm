module Blocks.Page exposing (viewBlock, viewList)

import Html exposing (Html)
import Html.Attributes as Attr
import Library.EditLink as EditLink
import Library.Own as Own
import Route exposing (Route)
import UI.Button as Button
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockView as BlockView
import Workouts.Prescription as Prescription
import Workouts.Workout as Workout exposing (Workout)


viewList : Links Route -> List Block -> Html msg
viewList links blocks =
    Screen.view (LinkedText.viewWord links (Word.definition Glossary.block) "Blocks")
        (Button.secondaryLink { label = "New block", href = Route.toHref Route.NewBlock }
            :: ([ WarmUp, SkillBlock, Main Strength, Main Metcon ]
                    |> List.map
                        (\kind ->
                            blocks
                                |> List.filter (\block -> block.kind == kind)
                                |> Screen.sectionUnlessEmpty (LinkedText.viewWord links (WordFor.kind kind) (Block.kindName kind)) viewRows
                        )
               )
        )


viewRows : List Block -> Html msg
viewRows =
    List.map (\block -> { title = block.name, detail = Own.sayWhenOwn block (Block.describeWithNeeds block), href = Route.toHref (Route.Block block.id) })
        >> RowList.links


viewBlock : Links Route -> { paired : List Block, workouts : List Workout } -> Block -> Html msg
viewBlock links { paired, workouts } block =
    Screen.view (Html.text block.name)
        [ case Block.needs { sets = Prescription.allSets block.prescription, company = block.company } of
            [] ->
                Html.text ""

            needed ->
                Html.p [ Attr.class "-mt-3 text-center text-detail text-ink-soft" ] (LinkedText.view links (String.join " · " needed))
        , BlockView.view links block
        , Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.pairing) "Goes well with") viewRows paired
        , Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.workout) "Workouts with this block") viewWorkouts workouts
        , EditLink.view block Route.EditBlock
        ]


viewWorkouts : List Workout -> Html msg
viewWorkouts =
    List.map (\workout -> { title = workout.name, detail = Own.sayWhenOwn workout (Workout.describeWithNeeds workout), href = Route.toHref (Route.Workout workout.id) })
        >> RowList.links
