module Wiki.Links exposing (Links, Piece(..), addTo, find, fromNames, none, without)

{-| Finds the words that have a page of their own in a text. It cannot tell apart two
meanings of a word, so the texts of the wiki use each word in one meaning only.
-}

import List.Extra as List


type Links page
    = Links (List ( String, Maybe page ))


type Piece page
    = Text String
    | Link String page


{-| For where a stray tap would take you away from what you are doing.
-}
none : Links page
none =
    Links []


fromNames : List ( String, page ) -> Links page
fromNames names =
    names
        |> List.map (Tuple.mapBoth singular Just)
        |> List.sortBy (Tuple.first >> String.length >> negate)
        |> Links


singular : String -> String
singular name =
    let
        lowerCase : String
        lowerCase =
            String.toLower name
    in
    if String.endsWith "s" lowerCase then
        String.dropRight 1 lowerCase

    else
        lowerCase


find : String -> Links page -> Maybe page
find name (Links names) =
    names |> List.find (\( known, _ ) -> known == singular name) |> Maybe.andThen Tuple.second


{-| The names of the page are still known, so that "main block" does not become a link to "block".
-}
without : page -> Links page -> Links page
without page (Links names) =
    names
        |> List.map
            (Tuple.mapSecond
                (\known ->
                    if known == Just page then
                        Nothing

                    else
                        known
                )
            )
        |> Links


{-| Links only the first mention of a word.
-}
addTo : String -> Links page -> List (Piece page)
addTo text links =
    addFrom { atWordStart = True, plain = "", pieces = [] } text links


addFrom : { atWordStart : Bool, plain : String, pieces : List (Piece page) } -> String -> Links page -> List (Piece page)
addFrom { atWordStart, plain, pieces } text links =
    case String.uncons text of
        Nothing ->
            List.reverse (endPlain plain pieces)

        Just ( character, others ) ->
            case
                if atWordStart then
                    longestAtStart text links

                else
                    Nothing
            of
                Just ( mention, Just page ) ->
                    addFrom
                        { atWordStart = False, plain = "", pieces = Link mention page :: endPlain plain pieces }
                        (String.dropLeft (String.length mention) text)
                        (without page links)

                Just ( mention, Nothing ) ->
                    addFrom
                        { atWordStart = False, plain = plain ++ mention, pieces = pieces }
                        (String.dropLeft (String.length mention) text)
                        links

                Nothing ->
                    addFrom
                        { atWordStart = not (isInWord character), plain = plain ++ String.fromChar character, pieces = pieces }
                        others
                        links


endPlain : String -> List (Piece page) -> List (Piece page)
endPlain plain pieces =
    if plain == "" then
        pieces

    else
        Text plain :: pieces


longestAtStart : String -> Links page -> Maybe ( String, Maybe page )
longestAtStart text (Links names) =
    names
        |> List.filterMap (\( name, page ) -> mentionAtStart text name |> Maybe.map (\mention -> ( mention, page )))
        |> List.head


mentionAtStart : String -> String -> Maybe String
mentionAtStart text name =
    [ String.length name + 1, String.length name ]
        |> List.map (\length -> String.left length text)
        |> List.find (\mention -> singular mention == name && endsWord (String.dropLeft (String.length mention) text))


endsWord : String -> Bool
endsWord text =
    String.uncons text |> Maybe.map (Tuple.first >> isInWord >> not) |> Maybe.withDefault True


isInWord : Char -> Bool
isInWord character =
    Char.isAlphaNum character || character == '-'
