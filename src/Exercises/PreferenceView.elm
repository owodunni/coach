module Exercises.PreferenceView exposing (viewInCorner, viewInRow)

import Exercises.Exercise exposing (Exercise)
import Exercises.Preference exposing (Preference(..))
import Html exposing (Html)
import Html.Attributes as Attr
import UI.Button as Button
import UI.Icon as Icon
import UI.Optional as Optional


{-| The star is last, so that it stays under your finger when the other goes.
-}
viewInCorner : { chosen : Maybe Preference, onToggle : Preference -> msg } -> Exercise -> List (Html msg)
viewInCorner { chosen, onToggle } { name } =
    [ Optional.unless (chosen == Just Favourite)
        (Button.switch
            { label = "Avoid: " ++ name
            , off = Icon.avoid
            , on = Icon.avoided
            , isOn = chosen == Just Avoided
            , onPress = onToggle Avoided
            }
        )
    , Optional.unless (chosen == Just Avoided)
        (Button.star { name = name, isStarred = chosen == Just Favourite, onStar = onToggle Favourite })
    ]


viewInRow : { chosen : Maybe Preference, onStar : msg } -> Exercise -> Html msg
viewInRow { chosen, onStar } { name } =
    Html.span [ Attr.class "text-ink-soft" ]
        [ if chosen == Just Avoided then
            Html.span
                [ Attr.attribute "role" "img"
                , Attr.attribute "aria-label" ("Avoided: " ++ name)
                , Attr.class "flex size-11 items-center justify-center"
                ]
                [ Icon.avoided ]

          else
            Button.star { name = name, isStarred = chosen == Just Favourite, onStar = onStar }
        ]
