module Fuzzers exposing (blank, nameInput)

import Fuzz exposing (Fuzzer)


blank : Fuzzer String
blank =
    Fuzz.listOfLengthBetween 0 5 (Fuzz.oneOfValues [ ' ', '\t', '\n' ])
        |> Fuzz.map String.fromList


nameInput : Fuzzer String
nameInput =
    Fuzz.map3 (\before letter after -> before ++ String.fromChar letter ++ after)
        Fuzz.string
        (Fuzz.oneOfValues [ 'a', 'Ö', '李' ])
        Fuzz.string
