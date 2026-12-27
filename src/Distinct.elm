module Distinct exposing (by, byId)

import Set exposing (Set)


by : (a -> key) -> List a -> List a
by toKey =
    List.foldr (\item others -> item :: List.filter (\other -> toKey other /= toKey item) others) []


{-| Also for long lists: the time it takes grows with the list, and not with its square, as `by` does.
-}
byId : List { a | id : String } -> List { a | id : String }
byId items =
    List.foldl addNew ( Set.empty, [] ) items
        |> Tuple.second
        |> List.reverse


addNew : { a | id : String } -> ( Set String, List { a | id : String } ) -> ( Set String, List { a | id : String } )
addNew item ( ids, found ) =
    if Set.member item.id ids then
        ( ids, found )

    else
        ( Set.insert item.id ids, item :: found )
