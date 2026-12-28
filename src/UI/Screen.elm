module UI.Screen exposing (card, message, section, sectionUnlessEmpty, titleBesideAction, view, viewHeroTitle, viewWithActions, viewWithSearch)

import Html exposing (Html)
import Html.Attributes as Attr


view : Html msg -> List (Html msg) -> Html msg
view title content =
    Html.div [ Attr.class "mx-auto flex w-full max-w-page flex-col gap-4 flex-1 clear-of-bar px-4 pb-6" ] (viewTitle title :: content)


{-| What you do next stays at the bottom of the screen, and what comes before scrolls behind it.
-}
viewWithActions : List (Html msg) -> Html msg -> List (Html msg) -> Html msg
viewWithActions actions title content =
    Html.div [ Attr.class "mx-auto flex w-full max-w-page flex-1 flex-col gap-4 px-4" ]
        (viewTitle title
            :: content
            ++ [ Html.div [ Attr.class "mt-auto flex flex-col gap-2 screen-actions" ] actions ]
        )


{-| The title scrolls away, and the search takes its place between the icons that Main puts there. As soon as
you type, `UI/searchBar.ts` scrolls back to the first of what you find.
-}
viewWithSearch : { title : Html msg, search : List (Html msg) } -> List (Html msg) -> Html msg
viewWithSearch { title, search } content =
    Html.div [ Attr.class "mx-auto flex w-full max-w-page flex-col gap-4 flex-1 clear-of-bar screen-with-search px-4 pb-6" ]
        (viewTitle title
            :: Html.node "search-bar" [ Attr.class "flex gap-2 screen-search" ] search
            :: content
        )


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
    Html.h1 [ Attr.class "flex min-h-12 items-center screen-title pt-1 text-title", ground ] [ Html.span [] [ title ] ]


{-| For a name of any length, on a screen where Main puts an action beside the gear.
-}
titleBesideAction : String -> Html msg
titleBesideAction title =
    Html.span [ Attr.class "block px-10" ] [ Html.text title ]


section : Html msg -> Html msg -> Html msg
section title content =
    Html.section [ Attr.class "flex flex-col gap-2" ]
        [ Html.h2 [ Attr.class "text-section" ] [ title ]
        , content
        ]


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
