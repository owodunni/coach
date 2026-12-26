module Exercises.Source exposing (Address, Source, addressFrom, href)

import Url exposing (Protocol(..))


type alias Source =
    { title : String
    , address : Address
    }


{-| Only `https://`, so that opening a source can never run a script.
-}
type Address
    = Address String


addressFrom : String -> Maybe Address
addressFrom text =
    case Url.fromString text of
        Just { protocol, host } ->
            if protocol == Https && String.contains "." host && not (String.any isSpace text) then
                Just (Address text)

            else
                Nothing

        Nothing ->
            Nothing


isSpace : Char -> Bool
isSpace character =
    character == ' ' || character == '\n'


href : Address -> String
href (Address text) =
    text
