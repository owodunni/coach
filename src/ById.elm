module ById exposing (find, toDict)

import Dict exposing (Dict)


find : String -> List { a | id : String } -> Maybe { a | id : String }
find id =
    List.filter (\item -> item.id == id) >> List.head


{-| Like `find`, it has the first of those with the same id.
-}
toDict : List { a | id : String } -> Dict String { a | id : String }
toDict =
    List.foldr (\item -> Dict.insert item.id item) Dict.empty
