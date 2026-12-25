module StyleSheet exposing (Selector, Utility, selectors, utilities)

{-| Reads our style sheets as Prettier formats them.
-}

import Elm.Syntax.Range exposing (Location, Range)
import Regex exposing (Regex)


type alias Utility =
    { name : String, body : String, range : Range }


type alias Selector =
    { text : String, range : Range }


utilities : String -> List Utility
utilities css =
    Regex.find (regex "@utility (\\S+) \\{([\\s\\S]*?)\\n\\}") (blank comments css)
        |> List.filterMap
            (\{ index, submatches } ->
                case submatches of
                    (Just name) :: body :: _ ->
                        Just
                            { name = name
                            , body = body |> Maybe.withDefault "" |> String.words |> String.join " "
                            , range = rangeAt index ("@utility " ++ name) css
                            }

                    _ ->
                        Nothing
            )


{-| The classes, attributes, pseudo-classes and elements that rules select, also inside `@media`.
-}
selectors : String -> List Selector
selectors css =
    Regex.find (regex "[^{};]+(?=\\{)") (blank (comments ++ "|\"[^\"\\n]*\"|'[^'\\n]*'") css)
        |> List.filter (.match >> String.trimLeft >> String.startsWith "@" >> not)
        |> List.concatMap
            (\rule ->
                Regex.find (regex selector) rule.match
                    |> List.map
                        (\{ match, index } ->
                            let
                                start : Int
                                start =
                                    rule.index + index

                                text : String
                                text =
                                    String.slice start (start + String.length match) css
                            in
                            { text = text, range = rangeAt start text css }
                        )
            )


{-| Only the arguments of `:is` and the like are selectors themselves, not those of `:nth-child`.
-}
selector : String
selector =
    String.join "|"
        [ "\\[[^\\]]*\\]"
        , ":(is|not|has|where)\\b"
        , "::?[\\w-]+(\\([^)]*\\))?"
        , "[\\d.]+%"
        , "[.#]?[\\w-]+"
        ]


rangeAt : Int -> String -> String -> Range
rangeAt start text css =
    { start = locationAt start css, end = locationAt (start + String.length text) css }


locationAt : Int -> String -> Location
locationAt offset css =
    let
        before : List String
        before =
            String.left offset css |> String.lines
    in
    { row = List.length before
    , column = before |> List.reverse |> List.head |> Maybe.withDefault "" |> String.length |> (+) 1
    }


comments : String
comments =
    "/\\*[\\s\\S]*?\\*/"


{-| Keeps every other character in its place.
-}
blank : String -> String -> String
blank pattern =
    Regex.replace (regex pattern) (.match >> Regex.replace (regex ".") (always " "))


regex : String -> Regex
regex =
    Regex.fromString >> Maybe.withDefault Regex.never
