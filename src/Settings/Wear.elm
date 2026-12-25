port module Settings.Wear exposing (wear, wearPlatform)

import Settings.Look as Look exposing (Look)
import Settings.Platform as Platform exposing (Platform)


port wearLook : { appearance : String, theme : String } -> Cmd msg


port wearPlatformId : String -> Cmd msg


{-| Shows the whole app in this look, now and the next time it opens.
-}
wear : Look -> Cmd msg
wear { appearance, theme } =
    wearLook { appearance = Look.appearanceId appearance, theme = Look.themeId theme }


wearPlatform : Platform -> Cmd msg
wearPlatform =
    Platform.id >> wearPlatformId
