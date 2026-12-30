module Sentence exposing (capitalized, shorten)


capitalized : String -> String
capitalized text =
    String.toUpper (String.left 1 text) ++ String.dropLeft 1 text


shorten : List String -> String
shorten names =
    if List.length names <= 4 then
        String.join ", " names

    else
        String.join ", " (List.take 3 names) ++ " and " ++ String.fromInt (List.length names - 3) ++ "\u{00A0}more"
