module ById exposing (find)


find : String -> List { a | id : String } -> Maybe { a | id : String }
find id =
    List.filter (\item -> item.id == id) >> List.head
