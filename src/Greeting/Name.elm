module Greeting.Name exposing (Name, fromInput, toString)


type Name
    = Name String


fromInput : String -> Maybe Name
fromInput input =
    case String.trim input of
        "" ->
            Nothing

        trimmed ->
            Just (Name trimmed)


toString : Name -> String
toString (Name name) =
    name
