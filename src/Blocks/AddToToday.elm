module Blocks.AddToToday exposing (Msg(..), viewButton, viewIcon)

import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import UI.Button as Button
import UI.Icon as Icon
import Workouts.Block exposing (Block)
import Workouts.Remix as Remix
import Workouts.Workout exposing (Workout)


type Msg
    = AddBlock Workout Block
    | RemoveBlock Workout Int


viewIcon : Workout -> Block -> Html Msg
viewIcon today block =
    case addOrRemove today block of
        Just ((AddBlock _ _) as add) ->
            Button.icon { label = "Add " ++ block.name ++ " to today's workout", icon = Html.span [ Attr.class "text-icon text-accent" ] [ Icon.more ], onPress = add }

        Just ((RemoveBlock _ _) as remove) ->
            Button.icon { label = "Remove " ++ block.name ++ " from today's workout", icon = Html.span [ Attr.class "text-accent" ] [ Icon.check ], onPress = remove }

        Nothing ->
            Html.text ""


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
    case NonEmpty.toList today.blocks |> List.indexedMap Tuple.pair |> List.filter (\( _, { id } ) -> id == block.id) of
        ( number, _ ) :: _ ->
            Remix.removeBlock number today |> Maybe.map (\_ -> RemoveBlock today number)

        [] ->
            Just (AddBlock today block)
