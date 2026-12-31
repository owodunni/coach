module UI.Screen exposing (besideActions, card, message, section, sectionTitle, sectionUnlessEmpty, stepTitleId, titleBelowActions, titleBesideActions, view, viewHeroTitle, viewStep, viewStepSearch, viewWithActions, viewWithSearch)

import Html exposing (Html)
import Html.Attributes as Attr
import UI.Optional as Optional


view : Html msg -> List (Html msg) -> Html msg
view title content =
    Html.div [ Attr.class "mx-auto flex w-full max-w-page flex-col gap-4 flex-1 clear-of-bar px-4 pb-6" ] (viewTitle title :: content)


{-| What you do next stays at the bottom of the screen, and what comes before scrolls behind it.
-}
viewWithActions : List (Html msg) -> Html msg -> List (Html msg) -> Html msg
viewWithActions actions title content =
    viewAboveActions actions (viewTitle title :: content)


viewAboveActions : List (Html msg) -> List (Html msg) -> Html msg
viewAboveActions actions content =
    Html.div [ Attr.class "mx-auto flex w-full max-w-page flex-1 flex-col gap-4 px-4" ]
        (content ++ [ Html.div [ Attr.class "mt-auto flex flex-col gap-2 screen-actions" ] actions ])


{-| One of a few screens that you go through. How far you are in the questions takes the place of the title in the bar, because a
question is too long for it. A screen that asks nothing has its title in the middle. The focus moves to the title, so that a screen reader says it.
What is within reach of your thumb is just above the action. Not for what grows or shrinks, as the title would move.
-}
viewStep : { progress : Maybe { number : Int, of_ : Int }, title : String, isWithinReach : Bool, action : Html msg } -> List (Html msg) -> Html msg
viewStep { progress, title, isWithinReach, action } content =
    let
        part : Int -> Int -> Html msg
        part number index =
            Html.span
                [ Attr.class "h-1.5 flex-1 rounded-handle"
                , Attr.class
                    (if index <= number then
                        "material-progress-done"

                     else
                        "material-progress"
                    )
                ]
                []
    in
    viewAboveActions [ action ]
        (Html.div [ Attr.class "-mx-4 flex min-h-13 items-center stays-at-top screen-title pt-2" ]
            [ progress
                |> Optional.view
                    (\{ number, of_ } ->
                        Html.div
                            [ Attr.class "flex w-24 gap-1.5 text-accent"
                            , Attr.attribute "role" "img"
                            , Attr.attribute "aria-label" ("Question " ++ String.fromInt number ++ " of " ++ String.fromInt of_)
                            ]
                            (List.range 1 of_ |> List.map (part number))
                    )
            ]
            :: Optional.when isWithinReach (Html.div [ Attr.class "grow" ] [])
            :: Html.h1
                [ Attr.id stepTitleId
                , Attr.tabindex -1
                , Attr.class "text-heading"
                , Attr.class
                    (if progress == Nothing then
                        "text-center"

                     else
                        ""
                    )
                ]
                [ Html.text title ]
            :: content
        )


stepTitleId : String
stepTitleId =
    "step-title"


{-| The title scrolls away, and the search takes its place between the icons that Main puts there.
-}
viewWithSearch : { title : Html msg, search : List (Html msg) } -> List (Html msg) -> Html msg
viewWithSearch { title, search } content =
    view title (viewSearchBar (Attr.class "flex gap-2 screen-search") search :: content)


{-| Stays below how far you are.
-}
viewStepSearch : Html msg -> Html msg
viewStepSearch search =
    viewSearchBar (Attr.class "-mx-4 -my-2 top-13 px-4 py-2") [ search ]


viewSearchBar : Html.Attribute msg -> List (Html msg) -> Html msg
viewSearchBar place =
    Html.node "search-bar" [ Attr.class "stays-at-top search-place", place ]


viewTitle : Html msg -> Html msg
viewTitle =
    viewTitleOn (Attr.class "-mx-4")


{-| Goes beside the hero, not inside it: it only stays at the top for as long as what it is in. The hero starts
behind it, where the title fades out.
-}
viewHeroTitle : Html msg -> Html msg
viewHeroTitle =
    viewTitleOn (Attr.class "-mb-4 material-hero")


{-| Leaves room on both sides for the icons that Main puts there.
-}
viewTitleOn : Html.Attribute msg -> Html msg -> Html msg
viewTitleOn ground title =
    Html.h1 [ Attr.class "flex min-h-13 items-center stays-at-top screen-title pt-2 text-title", ground ] [ Html.span [] [ title ] ]


{-| For a name of any length, on a screen where Main puts two actions beside the profile. The room for them is only on their
side, so that enough is left on a narrow phone.
-}
titleBesideActions : String -> Html msg
titleBesideActions title =
    Html.span [ Attr.class "block", besideActions ] [ Html.text title ]


{-| For what goes with that title, to be in the middle below it.
-}
besideActions : Html.Attribute msg
besideActions =
    Attr.class "pr-22"


{-| The same for three, which leave too little beside them.
-}
titleBelowActions : String -> Html msg
titleBelowActions title =
    Html.span [ Attr.class "block pt-12" ] [ Html.text title ]


section : Html msg -> Html msg -> Html msg
section title content =
    Html.section [ Attr.class "flex flex-col gap-2" ]
        [ sectionTitle title
        , content
        ]


sectionTitle : Html msg -> Html msg
sectionTitle title =
    Html.h2 [ Attr.class "text-section" ] [ title ]


sectionUnlessEmpty : Html msg -> (List a -> Html msg) -> List a -> Html msg
sectionUnlessEmpty title viewItems items =
    if List.isEmpty items then
        Html.text ""

    else
        section title (viewItems items)


card : List (Html msg) -> Html msg
card =
    Html.section [ Attr.class "flex flex-col gap-3 material-card rounded-card p-4" ]


message : List (Html msg) -> Html msg
message text =
    Html.p [ Attr.class "text-ink-soft", Attr.attribute "role" "status" ] text
