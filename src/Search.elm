module Search exposing (isIn)


isIn : String -> String -> Bool
isIn text search =
    String.contains (search |> String.trim |> String.toLower) (String.toLower text)
