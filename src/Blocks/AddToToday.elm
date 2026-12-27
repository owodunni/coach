module Blocks.AddToToday exposing (Effect(..), Msg, update, viewButton, viewIcon)

{-| Puts a block in today's workout, or takes it out again, in the list of blocks and on the page of one.
-}

import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import UI.Button as Button
import UI.Icon as Icon
import Workouts.Block exposing (Block)
import Workouts.Remix as Remix
import Workouts.Workout exposing (Workout)


type Msg
    = AddPressed Workout Block
    | RemovePressed Workout Int


type Effect
    = AddBlock Workout Block
    | RemoveBlock Workout Int


update : Msg -> Effect
update msg =
    case msg of
        AddPressed workout block ->
            AddBlock workout block

        RemovePressed workout number ->
            RemoveBlock workout number


type InToday
    = NotIn
    | InAs Int
    | NeededIn


inToday : Workout -> Block -> InToday
inToday today block =
    case NonEmpty.toList today.blocks |> List.indexedMap Tuple.pair |> List.filter (\( _, { id } ) -> id == block.id) of
        ( number, _ ) :: _ ->
            if Remix.removeBlock number today == Nothing then
                NeededIn

            else
                InAs number

        [] ->
            NotIn


viewIcon : Workout -> Block -> Html Msg
viewIcon today block =
    case inToday today block of
        NotIn ->
            Button.icon { label = "Add " ++ block.name ++ " to today's workout", icon = Html.span [ Attr.class "text-icon text-accent" ] [ Icon.more ], onPress = AddPressed today block }

        InAs number ->
            Button.icon { label = "Remove " ++ block.name ++ " from today's workout", icon = Html.span [ Attr.class "text-accent" ] [ Icon.check ], onPress = RemovePressed today number }

        NeededIn ->
            Html.text ""


viewButton : Workout -> Block -> List (Html Msg)
viewButton today block =
    case inToday today block of
        NotIn ->
            [ Button.primary { label = "Add to today's workout", onPress = AddPressed today block } ]

        InAs number ->
            [ Button.secondary { label = "Remove from today's workout", onPress = RemovePressed today number } ]

        NeededIn ->
            []
