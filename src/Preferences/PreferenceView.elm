module Preferences.PreferenceView exposing (Choosing, Options, chips, explainNone, forSubject, sayChange, viewEffect, viewInCorner, viewInRow, viewWithEffect)

import Html exposing (Html)
import Html.Attributes as Attr
import Preferences.Preference as Preference exposing (Preference(..), Preferences, Subject)
import Route exposing (Route)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Optional as Optional
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


{-| For a page that shows several things you can choose.
-}
type alias Choosing msg =
    { preferences : Preferences, onToggle : Subject -> Preference -> msg }


type alias Options msg =
    { name : String, chosen : Maybe Preference, onToggle : Preference -> msg }


forSubject : Choosing msg -> Subject -> String -> Options msg
forSubject { preferences, onToggle } subject name =
    { name = name, chosen = Preference.chosenFor subject preferences, onToggle = onToggle subject }


{-| The star is last, so that it stays under your finger when the other goes.
-}
viewInCorner : Choosing msg -> Subject -> String -> List (Html msg)
viewInCorner choosing subject name =
    let
        options : Options msg
        options =
            forSubject choosing subject name
    in
    [ Optional.when (Preference.canAvoid subject && options.chosen /= Just Favourite) (viewAvoid options)
    , Optional.unless (options.chosen == Just Avoided) (viewStar options)
    ]


{-| Always there, because a screen reader only tells what changes inside it.
-}
viewEffect : Links Route -> Html.Attribute msg -> Maybe Preference -> Html msg
viewEffect links place chosen =
    let
        viewLine : Html msg -> String -> Html msg
        viewLine icon effect =
            Html.p [ Attr.class "flex items-center gap-1 whitespace-nowrap text-detail text-ink-soft small-icons", place ]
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


chips : { chosen : Maybe Preference, onChoose : Preference -> msg } -> List (Choice.Chip msg)
chips { chosen, onChoose } =
    let
        chip : String -> Html msg -> Preference -> Choice.Chip msg
        chip label icon preference =
            { label = label, icon = Just icon, chosen = chosen == Just preference, onPress = onChoose preference }
    in
    [ chip "Favourites" Icon.star Favourite, chip "Avoided" Icon.avoid Avoided ]


explainNone : { one : String, article : String } -> Preference -> String
explainNone { one, article } preference =
    case preference of
        Favourite ->
            "You have no favourites yet: press the star of " ++ article ++ " " ++ one ++ "."

        Avoided ->
            "You avoid no " ++ one ++ " yet: press the circle with a line through it on the page of one."


{-| Without "is" or "are", as a name can be one or many.
-}
sayChange : String -> Preference -> { isChosen : Bool } -> String
sayChange name preference { isChosen } =
    case ( preference, isChosen ) of
        ( Favourite, True ) ->
            name ++ " added to favourites"

        ( Favourite, False ) ->
            name ++ " removed from favourites"

        ( Avoided, True ) ->
            "You avoid " ++ name

        ( Avoided, False ) ->
            "You no longer avoid " ++ name


{-| For the line below a title, which stays where it is when you choose.
-}
viewWithEffect : Links Route -> Html.Attribute msg -> Maybe Preference -> Html msg -> Html msg
viewWithEffect links place chosen line =
    Html.div [ Attr.class "-mt-3" ]
        [ line
        , Html.div [ place ] [ viewEffect links (Attr.class "mx-auto w-fit") chosen ]
        ]


{-| You start to avoid something only on its page.
-}
viewInRow : Options msg -> Html msg
viewInRow ({ chosen } as options) =
    Html.span [ Attr.class "text-ink-soft" ]
        [ if chosen == Just Avoided then
            viewAvoid options

          else
            viewStar options
        ]


viewAvoid : Options msg -> Html msg
viewAvoid { name, chosen, onToggle } =
    Button.switch { label = "Avoid: " ++ name, off = Icon.avoid, on = Icon.avoided, isOn = chosen == Just Avoided, onPress = onToggle Avoided }


viewStar : Options msg -> Html msg
viewStar { name, chosen, onToggle } =
    Button.star { name = name, isStarred = chosen == Just Favourite, onStar = onToggle Favourite }
