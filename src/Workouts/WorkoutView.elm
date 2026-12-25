module Workouts.WorkoutView exposing (viewBlocks, viewTimeAndNeeds)

import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.BlockView as BlockView
import Workouts.Workout as Workout exposing (Workout)


viewTimeAndNeeds : Links Route -> Workout -> List (Html msg)
viewTimeAndNeeds links workout =
    let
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
    Html.text (Workout.timeNeeded workout) :: equipment ++ company |> List.intersperse (Html.text " · ")


viewBlocks : Links Route -> { heading : BlockView.Heading msg, explanation : Block -> List (Html msg) } -> Workout -> NonEmpty { block : Block, rounds : Html msg } -> Html msg
viewBlocks links { heading, explanation } workout blocks =
    let
        isWholeWorkout : Block -> Bool
        isWholeWorkout { name } =
            NonEmpty.length blocks == 1 && name == workout.name
    in
    Html.div [ Attr.class "flex flex-col gap-5" ]
        (NonEmpty.toList blocks
            |> List.map
                (\{ block, rounds } ->
                    BlockView.viewInWorkout links { heading = heading, isWholeWorkout = isWholeWorkout block, explanation = explanation block } rounds block
                )
        )
