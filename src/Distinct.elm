module Distinct exposing (byId)


byId : List { a | id : String } -> List { a | id : String }
byId =
    List.foldr (\item others -> item :: List.filter (\{ id } -> id /= item.id) others) []
