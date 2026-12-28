module Blocks.AddToToday exposing (Msg(..), viewButton)

import Html exposing (Html)
import NonEmpty
import UI.Button as Button
import Workouts.Block exposing (Block)
import Workouts.Remix as Remix
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout exposing (Workout)


type Msg
    = AddBlock Workout Block
    | RemoveBlock Workout Int


viewButton : Workout -> Block -> Maybe (Html Msg)
viewButton today block =
    addOrRemove today block
        |> Maybe.map
            (\msg ->
                case msg of
                    AddBlock _ _ ->
                        Button.primary { label = "Add to today's workout", onPress = msg }

                    RemoveBlock _ _ ->
                        Button.secondary { label = "Remove from today's workout", onPress = msg }
            )


{-| Nothing for a block that today's workout cannot do without.
-}
addOrRemove : Workout -> Block -> Maybe Msg
addOrRemove today block =
    case NonEmpty.toList today.blocks |> List.indexedMap Tuple.pair |> List.filter (Tuple.second >> WithSubstitutes.isOf block.id) of
        ( number, _ ) :: _ ->
            Remix.removeBlock number today |> Maybe.map (\_ -> RemoveBlock today number)

        [] ->
            Just (AddBlock today block)
