module Exercises.Video exposing (Video, fromId, id, playerAddress)

{-| Only what YouTube uses as an id gets into the address of the player.
-}


type Video
    = Video String


fromId : String -> Maybe Video
fromId text =
    if String.length text == 11 && String.all isInId text then
        Just (Video text)

    else
        Nothing


isInId : Char -> Bool
isInId char =
    Char.isAlphaNum char || char == '-' || char == '_'


id : Video -> String
id (Video text) =
    text


playerAddress : Video -> String
playerAddress (Video text) =
    "https://www.youtube-nocookie.com/embed/" ++ text ++ "?playsinline=1&rel=0"
