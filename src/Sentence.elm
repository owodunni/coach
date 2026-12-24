module Sentence exposing (capitalized)


capitalized : String -> String
capitalized text =
    String.toUpper (String.left 1 text) ++ String.dropLeft 1 text
