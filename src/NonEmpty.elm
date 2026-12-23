module NonEmpty exposing (NonEmpty, getCycling, map, toList)


type alias NonEmpty a =
    ( a, List a )


toList : NonEmpty a -> List a
toList ( first, others ) =
    first :: others


map : (a -> b) -> NonEmpty a -> NonEmpty b
map change ( first, others ) =
    ( change first, List.map change others )


getCycling : Int -> NonEmpty a -> a
getCycling index (( first, others ) as items) =
    toList items
        |> List.drop (modBy (1 + List.length others) index)
        |> List.head
        |> Maybe.withDefault first
