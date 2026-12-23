module NonEmpty exposing (NonEmpty, get, map, toList)

{-| A list with at least one item: the first, and the others.
-}


type alias NonEmpty a =
    ( a, List a )


toList : NonEmpty a -> List a
toList ( first, others ) =
    first :: others


map : (a -> b) -> NonEmpty a -> NonEmpty b
map change ( first, others ) =
    ( change first, List.map change others )


{-| Starts over when the index is past the end.
-}
get : Int -> NonEmpty a -> a
get index (( first, others ) as items) =
    toList items
        |> List.drop (modBy (1 + List.length others) index)
        |> List.head
        |> Maybe.withDefault first
