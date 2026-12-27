module Workouts.Pairings exposing (BlocksByPlace, Pairings, among, group, with)

import Dict exposing (Dict)
import Workouts.Block exposing (Block)


type Pairings
    = Pairings { byId : Dict String BlocksByPlace, naming : Dict String BlocksByPlace }


type alias BlocksByPlace =
    Dict Int Block


among : List Block -> Pairings
among blocks =
    Pairings { byId = group (.id >> List.singleton) blocks, naming = group .pairings blocks }


{-| The same as every block that `Block.arePaired` with it.
-}
with : Block -> Pairings -> BlocksByPlace
with { id, pairings } (Pairings { byId, naming }) =
    pairings
        |> List.filterMap (\other -> Dict.get other byId)
        |> List.foldl Dict.union (Dict.get id naming |> Maybe.withDefault Dict.empty)


group : (Block -> List String) -> List Block -> Dict String BlocksByPlace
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
