module Workouts.WorkoutView exposing (viewBlocks, viewList, viewSummary)

import Html exposing (Html)
import Html.Attributes as Attr
import Library.Own as Own
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import UI.RowList as RowList
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Block, Company(..))
import Workouts.BlockView as BlockView
import Workouts.Workout as Workout exposing (Workout)


viewList : List Workout -> Html msg
viewList =
    List.map (\workout -> { title = workout.name, detail = Own.describeWorkout workout, href = Route.toHref (Route.Workout workout.id) })
        >> RowList.links


viewSummary : Links Route -> List (Html.Attribute msg) -> Workout -> Html msg
viewSummary links attributes workout =
    Html.div attributes [ Html.p [] (viewTimeAndNeeds links workout), viewOriginal links workout ]


viewOriginal : Links Route -> Workout -> Html msg
viewOriginal links { remix } =
    case remix of
        Just { original } ->
            Html.p [ Attr.class "min-h-11 py-2.5" ]
                [ LinkedText.viewWord links (Word.definition Glossary.remix) "Remix"
                , Html.text " of "
                , Html.a [ Attr.href (Route.toHref (Route.Workout original.id)), Attr.class "py-2.5 link-word" ] [ Html.text original.name ]
                ]

        Nothing ->
            Html.text ""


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


viewBlocks : Links Route -> BlockView.Heading msg -> Workout -> NonEmpty { block : Block, rounds : Html msg, onRemove : Maybe msg } -> Html msg
viewBlocks links heading workout blocks =
    let
        isWholeWorkout : Block -> Bool
        isWholeWorkout { name } =
            NonEmpty.length blocks == 1 && name == (Workout.original workout).name
    in
    Html.div [ Attr.class "flex flex-col gap-3" ]
        (NonEmpty.toList blocks
            |> List.map
                (\{ block, rounds, onRemove } ->
                    BlockView.viewInWorkout links { heading = heading, isWholeWorkout = isWholeWorkout block, onRemove = onRemove } rounds block
                )
        )
