module ById exposing (ById, find, from, get, group, map, union)

import Dict exposing (Dict)
import Id exposing (Id)
import List.Extra as List


type ById what item
    = ById (Dict String item)


find : Id what -> List { a | id : Id what } -> Maybe { a | id : Id what }
find id =
    List.find (\item -> item.id == id)


{-| Like `find`, it has the first of those with the same id.
-}
from : List { a | id : Id what } -> ById what { a | id : Id what }
from =
    List.foldr (\item -> Dict.insert (Id.toString item.id) item) Dict.empty >> ById


{-| Those with the same id stay in order.
-}
group : (item -> List (Id what)) -> List item -> ById what (List item)
group toIds =
    List.foldr
        (\item groups -> List.foldl (\id -> Dict.update (Id.toString id) (Maybe.withDefault [] >> (::) item >> Just)) groups (toIds item))
        Dict.empty
        >> ById


get : Id what -> ById what item -> Maybe item
get id (ById items) =
    Dict.get (Id.toString id) items


map : (a -> b) -> ById what a -> ById what b
map change (ById items) =
    ById (Dict.map (always change) items)


{-| The first goes before the second.
-}
union : ById what item -> ById what item -> ById what item
union (ById items) (ById others) =
    ById (Dict.union items others)
