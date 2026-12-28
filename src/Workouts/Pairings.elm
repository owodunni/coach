module Workouts.Pairings exposing (BlocksByPlace, Pairings, among, group, with)

import ById exposing (ById)
import Dict exposing (Dict)
import Id exposing (Id)
import Workouts.Block exposing (Block)


type Pairings
    = Pairings { byId : ById Id.Block BlocksByPlace, naming : ById Id.Block BlocksByPlace }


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
        |> List.filterMap (\other -> ById.get other byId)
        |> List.foldl Dict.union (ById.get id naming |> Maybe.withDefault Dict.empty)


group : (Block -> List (Id what)) -> List Block -> ById what BlocksByPlace
group toIds =
    List.indexedMap Tuple.pair
        >> ById.group (Tuple.second >> toIds)
        >> ById.map Dict.fromList
