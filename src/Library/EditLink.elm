module Library.EditLink exposing (view)

import Html exposing (Html)
import Library.Own as Own
import Route exposing (Route)
import UI.Button as Button


{-| What is in the library stays as it is: you change a copy.
-}
view : { a | id : String } -> (String -> Route) -> Html msg
view { id } toRoute =
    Button.secondaryLink
        { label =
            if Own.isOwn id then
                "Edit"

            else
                "Make my own version"
        , href = Route.toHref (toRoute id)
        }
