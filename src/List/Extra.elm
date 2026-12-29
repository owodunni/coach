module List.Extra exposing (find, last, numberOfFirst, removeAt)

{-| What `List` does not have. Import it `as List`, so that these read like its own.
-}


find : (a -> Bool) -> List a -> Maybe a
find isIt =
    List.filter isIt >> List.head


last : List a -> Maybe a
last =
    List.reverse >> List.head


{-| Counted from zero. Or the number after the last, when there is none.
-}
numberOfFirst : (a -> Bool) -> List a -> Int
numberOfFirst isIt items =
    items
        |> List.indexedMap Tuple.pair
        |> find (Tuple.second >> isIt)
        |> Maybe.map Tuple.first
        |> Maybe.withDefault (List.length items)


{-| Counted from zero.
-}
removeAt : Int -> List a -> List a
removeAt number items =
    List.take number items ++ List.drop (number + 1) items
