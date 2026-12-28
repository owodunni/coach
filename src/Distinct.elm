module Distinct exposing (by, byId, toggle)

import Set exposing (Set)


by : (a -> key) -> List a -> List a
by toKey =
    List.foldr (\item others -> item :: List.filter (\other -> toKey other /= toKey item) others) []


{-| Faster than `by` for a long list.
-}
byId : List { a | id : String } -> List { a | id : String }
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


addNew : { a | id : String } -> ( Set String, List { a | id : String } ) -> ( Set String, List { a | id : String } )
addNew item ( ids, found ) =
    if Set.member item.id ids then
        ( ids, found )

    else
        ( Set.insert item.id ids, item :: found )
