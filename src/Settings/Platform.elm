module Settings.Platform exposing (Platform, fromId, id, name, platforms)

{-| Whose look the app has, whatever it runs on. Only a preview lets you choose. An id is what the
style sheet calls it, and what is saved.
-}


type Platform
    = Android
    | Ios


platforms : List Platform
platforms =
    [ Android, Ios ]


{-| Every device but those of Apple gets the look of Android.
-}
fromId : Maybe String -> Platform
fromId saved =
    if saved == Just (id Ios) then
        Ios

    else
        Android


id : Platform -> String
id platform =
    case platform of
        Android ->
            "android"

        Ios ->
            "ios"


name : Platform -> String
name platform =
    case platform of
        Android ->
            "Android"

        Ios ->
            "iOS"
