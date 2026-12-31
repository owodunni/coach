module Preferences.PreferenceView exposing (Choosing, Options, chips, explainNone, forSubject, sayTakenBack, viewAbout, viewBelowFavourites, viewInCorner, viewInRow)

import Html exposing (Html)
import Html.Attributes as Attr
import Preferences.Preference as Preference exposing (Choosable, Preference(..), Preferences, Subject)
import Route exposing (Route)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Optional as Optional
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


{-| For a page that shows several things you can choose.
-}
type alias Choosing msg =
    { preferences : Preferences, onToggle : Choosable -> Preference -> msg }


type alias Options msg =
    { name : String, chosen : Maybe Preference, onToggle : Preference -> msg }


forSubject : Choosing msg -> Subject -> String -> Options msg
forSubject { preferences, onToggle } subject name =
    { name = name, chosen = Preference.chosenFor subject preferences, onToggle = onToggle { subject = subject, name = name } }


{-| Both are always there, so that neither moves from under your finger.
-}
viewInCorner : Choosing msg -> Subject -> String -> List (Html msg)
viewInCorner ({ preferences } as choosing) subject name =
    let
        options : Options msg
        options =
            forSubject choosing subject name

        unlessBlocked : Preference -> { label : String, icon : Html msg } -> (Options msg -> Html msg) -> Html msg
        unlessBlocked preference { label, icon } viewSwitch =
            if Preference.whyNotChoose preference subject preferences == Nothing then
                viewSwitch options

            else
                Button.unavailable { label = label, icon = icon, onPress = options.onToggle preference }
    in
    [ unlessBlocked Avoided { label = avoidLabel name, icon = Icon.avoid } viewAvoid
    , unlessBlocked Favourite { label = Button.starLabel name, icon = Icon.star } viewStar
    ]


chips : { chosen : Maybe Preference, onChoose : Preference -> msg } -> List (Choice.Chip msg)
chips { chosen, onChoose } =
    let
        chip : String -> Html msg -> Preference -> Choice.Chip msg
        chip label icon preference =
            { label = label, icon = Just icon, chosen = chosen == Just preference, onPress = onChoose preference }
    in
    [ chip "Favourites" Icon.star Favourite, chip "Avoided" Icon.avoid Avoided ]


explainNone : { one : String, article : String, canAvoidHere : Bool } -> Preference -> String
explainNone { one, article, canAvoidHere } preference =
    case preference of
        Favourite ->
            "You have no favourites yet: press the star of " ++ article ++ " " ++ one ++ "."

        Avoided ->
            "You avoid no "
                ++ one
                ++ " yet: press the circle with a line through it"
                ++ (if canAvoidHere then
                        "."

                    else
                        " on the page of one."
                   )


{-| Beside what a preference does is the icon you know from its button.
-}
viewAbout : Preference -> Html msg -> Html msg
viewAbout preference explanation =
    Html.div [ Attr.class "flex gap-4" ]
        [ Html.span [ Attr.class "shrink-0 text-accent" ]
            [ case preference of
                Favourite ->
                    Icon.starred

                Avoided ->
                    Icon.avoided
            ]
        , explanation
        ]


{-| Without "is" or "are", as a name can be one or many.
-}
sayTakenBack : String -> Preference -> String
sayTakenBack name preference =
    case preference of
        Favourite ->
            name ++ " removed from favourites"

        Avoided ->
            "You no longer avoid " ++ name


{-| A favourite is in the list as well, so that it stays under your finger when you star it there.
-}
viewBelowFavourites : Links Route -> { favourites : Maybe (List item), viewFavourites : List item -> Html msg, title : Maybe String } -> Html msg -> Html msg
viewBelowFavourites links { favourites, viewFavourites, title } list =
    case favourites of
        Just some ->
            Html.node "holds-place"
                [ Attr.class "flex flex-col gap-4" ]
                [ Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.favourite) "Favourites") viewFavourites some
                , Html.div [ Attr.class "flex flex-col gap-2" ]
                    [ Optional.unless (List.isEmpty some) (Optional.view (Html.text >> Screen.sectionTitle) title)
                    , list
                    ]
                ]

        Nothing ->
            list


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
    Button.switch { label = avoidLabel name, off = Icon.avoid, on = Icon.avoided, isOn = chosen == Just Avoided, onPress = onToggle Avoided }


avoidLabel : String -> String
avoidLabel name =
    "Avoid: " ++ name


viewStar : Options msg -> Html msg
viewStar { name, chosen, onToggle } =
    Button.star { name = name, isStarred = chosen == Just Favourite, onStar = onToggle Favourite }
