module Distinct exposing (by, byId)


by : (a -> key) -> List a -> List a
by toKey =
    List.foldr (\item others -> item :: List.filter (\other -> toKey other /= toKey item) others) []


byId : List { a | id : String } -> List { a | id : String }
byId =
    by .id
