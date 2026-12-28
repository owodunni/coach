module Distinct exposing (by, byId, toggle)

import Id exposing (Id)
import Set exposing (Set)


by : (a -> key) -> List a -> List a
by toKey =
    List.foldr (\item others -> item :: List.filter (\other -> toKey other /= toKey item) others) []


{-| Faster than `by` for a long list.
-}
byId : List { a | id : Id what } -> List { a | id : Id what }
byId items =
    List.foldl addNew ( Set.empty, [] ) items
        |> Tuple.second
        |> List.reverse


toggle : a -> List a -> List a
toggle item items =
    if List.member item items then
        List.filter ((/=) item) items

    else
        items ++ [ item ]


addNew : { a | id : Id what } -> ( Set String, List { a | id : Id what } ) -> ( Set String, List { a | id : Id what } )
addNew item ( ids, found ) =
    let
        id : String
        id =
            Id.toString item.id
    in
    if Set.member id ids then
        ( ids, found )

    else
        ( Set.insert id ids, item :: found )
