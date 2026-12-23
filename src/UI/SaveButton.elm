module UI.SaveButton exposing (view)

import Html exposing (Html)
import UI.Button as Button
import UI.Screen as Screen


{-| For the bottom of a screen. Until it can be saved, it says why not.
-}
view : Result (List (Html msg)) msg -> List (Html msg)
view result =
    case result of
        Ok onPress ->
            [ Button.primary { label = "Save", onPress = onPress } ]

        Err problem ->
            [ Screen.message problem, Button.disabled "Save" ]
