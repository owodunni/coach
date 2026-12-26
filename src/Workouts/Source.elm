module Workouts.Source exposing (Address, Source, addressFrom, href)

import Url exposing (Protocol(..))


type alias Source =
    { title : String
    , address : Address
    }


{-| Of a page on the web, so that a source never opens anything else.
-}
type Address
    = Address String


addressFrom : String -> Maybe Address
addressFrom text =
    case Url.fromString text |> Maybe.map (\{ protocol, host } -> ( protocol, String.contains "." host )) of
        Just ( Https, True ) ->
            if String.any (\character -> character == ' ' || character == '\n') text then
                Nothing

            else
                Just (Address text)

        _ ->
            Nothing


href : Address -> String
href (Address text) =
    text
