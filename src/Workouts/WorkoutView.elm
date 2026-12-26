module Workouts.WorkoutView exposing (viewBlocks, viewOriginal, viewTimeAndNeeds)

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


{-| Leads to nothing when the original is gone, and that page says so.
-}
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


viewBlocks : Links Route -> BlockView.Heading msg -> Workout -> NonEmpty { block : Block, rounds : Html msg } -> Html msg
viewBlocks links heading workout blocks =
    let
        isWholeWorkout : Block -> Bool
        isWholeWorkout { name } =
            NonEmpty.length blocks == 1 && name == (workout.remix |> Maybe.map (.original >> .name) |> Maybe.withDefault workout.name)
    in
    Html.div [ Attr.class "flex flex-col gap-5" ]
        (NonEmpty.toList blocks
            |> List.map
                (\{ block, rounds } ->
                    BlockView.viewInWorkout links { heading = heading, isWholeWorkout = isWholeWorkout block } rounds block
                )
        )
