port module Settings.Wear exposing (wear)

import Settings.Look as Look exposing (Look)


port wearLook : { appearance : String, theme : String } -> Cmd msg


{-| Shows the whole app in this look, now and the next time it opens.
-}
wear : Look -> Cmd msg
wear { appearance, theme } =
    wearLook { appearance = Look.appearanceId appearance, theme = Look.themeId theme }
