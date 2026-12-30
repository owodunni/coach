module Exercises.PreferenceView exposing (viewEffect, viewInCorner, viewInRow)

import Exercises.Exercise exposing (Exercise)
import Exercises.Preference exposing (Preference(..))
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Button as Button
import UI.Icon as Icon
import UI.Optional as Optional
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


{-| The star is last, so that it stays under your finger when the other goes.
-}
viewInCorner : { chosen : Maybe Preference, onToggle : Preference -> msg } -> Exercise -> List (Html msg)
viewInCorner ({ chosen } as options) exercise =
    [ Optional.unless (chosen == Just Favourite) (viewAvoid options exercise)
    , Optional.unless (chosen == Just Avoided) (viewStar options exercise)
    ]


{-| Always there, because a screen reader only tells what changes inside it.
-}
viewEffect : Links Route -> Maybe Preference -> Html msg
viewEffect links chosen =
    let
        viewLine : Html msg -> String -> Html msg
        viewLine icon effect =
            Html.p [ Attr.class "-mt-3 flex items-center justify-end gap-1 pb-2 text-detail text-ink-soft small-icons" ]
                [ Html.span [ Attr.class "text-accent" ] [ icon ]
                , Html.span [] [ LinkedText.viewWord links (Word.definition Glossary.workoutOfTheDay) "Workout of the day", Html.text (": " ++ effect) ]
                ]
    in
    Html.div [ Attr.attribute "aria-live" "polite" ]
        [ case chosen of
            Just Favourite ->
                viewLine Icon.starred "more often"

            Just Avoided ->
                viewLine Icon.avoided "never"

            Nothing ->
                Html.text ""
        ]


{-| You start to avoid an exercise only on its page.
-}
viewInRow : { chosen : Maybe Preference, onToggle : Preference -> msg } -> Exercise -> Html msg
viewInRow ({ chosen } as options) exercise =
    Html.span [ Attr.class "text-ink-soft" ]
        [ if chosen == Just Avoided then
            viewAvoid options exercise

          else
            viewStar options exercise
        ]


viewAvoid : { chosen : Maybe Preference, onToggle : Preference -> msg } -> Exercise -> Html msg
viewAvoid { chosen, onToggle } { name } =
    Button.switch { label = "Avoid: " ++ name, off = Icon.avoid, on = Icon.avoided, isOn = chosen == Just Avoided, onPress = onToggle Avoided }


viewStar : { chosen : Maybe Preference, onToggle : Preference -> msg } -> Exercise -> Html msg
viewStar { chosen, onToggle } { name } =
    Button.star { name = name, isStarred = chosen == Just Favourite, onStar = onToggle Favourite }
