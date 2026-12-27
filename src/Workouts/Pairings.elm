module Workouts.Pairings exposing (InOrder, Pairings, among, group, with)

{-| Finds the blocks that are paired with one, without looking at all the others.
-}

import Dict exposing (Dict)
import Workouts.Block exposing (Block)


type Pairings
    = Pairings { byId : Dict String InOrder, naming : Dict String InOrder }


{-| By their place in the list they came from. They keep its order when they are put together.
-}
type alias InOrder =
    Dict Int Block


among : List Block -> Pairings
among blocks =
    Pairings { byId = group (.id >> List.singleton) blocks, naming = group .pairings blocks }


{-| The same as every block that `Block.arePaired` with it.
-}
with : Block -> Pairings -> InOrder
with { id, pairings } (Pairings { byId, naming }) =
    pairings
        |> List.filterMap (\other -> Dict.get other byId)
        |> List.foldl Dict.union (Dict.get id naming |> Maybe.withDefault Dict.empty)


group : (Block -> List String) -> List Block -> Dict String InOrder
group toKeys blocks =
    blocks
        |> List.indexedMap Tuple.pair
        |> List.foldl
            (\( place, block ) groups ->
                List.foldl
                    (\key -> Dict.update key (Maybe.withDefault Dict.empty >> Dict.insert place block >> Just))
                    groups
                    (toKeys block)
            )
            Dict.empty
