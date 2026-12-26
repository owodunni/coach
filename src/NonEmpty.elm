module NonEmpty exposing (NonEmpty, add, fromList, getCycling, indexedMap, last, length, map, prepend, removeAt, toList, updateAt)


type alias NonEmpty a =
    ( a, List a )


toList : NonEmpty a -> List a
toList ( first, others ) =
    first :: others


fromList : List a -> Maybe (NonEmpty a)
fromList items =
    case items of
        first :: others ->
            Just ( first, others )

        [] ->
            Nothing


length : NonEmpty a -> Int
length ( _, others ) =
    1 + List.length others


last : NonEmpty a -> a
last ( first, others ) =
    List.reverse others |> List.head |> Maybe.withDefault first


map : (a -> b) -> NonEmpty a -> NonEmpty b
map change ( first, others ) =
    ( change first, List.map change others )


indexedMap : (Int -> a -> b) -> NonEmpty a -> NonEmpty b
indexedMap change ( first, others ) =
    ( change 0 first, List.indexedMap (\index -> change (index + 1)) others )


add : a -> NonEmpty a -> NonEmpty a
add item ( first, others ) =
    ( first, others ++ [ item ] )


prepend : a -> NonEmpty a -> NonEmpty a
prepend item items =
    ( item, toList items )


updateAt : Int -> a -> NonEmpty a -> NonEmpty a
updateAt index item ( first, others ) =
    if index == 0 then
        ( item, others )

    else
        ( first
        , List.indexedMap
            (\position other ->
                if position + 1 == index then
                    item

                else
                    other
            )
            others
        )


{-| Nothing when it would leave nothing.
-}
removeAt : Int -> NonEmpty a -> Maybe (NonEmpty a)
removeAt index items =
    toList items
        |> List.indexedMap Tuple.pair
        |> List.filter (\( position, _ ) -> position /= index)
        |> List.map Tuple.second
        |> fromList


getCycling : Int -> NonEmpty a -> a
getCycling index (( first, others ) as items) =
    toList items
        |> List.drop (modBy (1 + List.length others) index)
        |> List.head
        |> Maybe.withDefault first
