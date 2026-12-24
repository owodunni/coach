module Wiki.LinkedText exposing (view, viewPill, viewWord)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Wiki.Links as Links exposing (Links, Piece(..))
import Wiki.Word exposing (Definition)


view : Links Route -> String -> List (Html msg)
view links text =
    Links.addTo text links
        |> List.map
            (\piece ->
                case piece of
                    Text plain ->
                        Html.text plain

                    Link mention route ->
                        viewLink [] route mention
            )


{-| For a label that stands alone, whatever it says. The padding makes it easier to tap without
moving anything.
-}
viewWord : Links Route -> Definition -> String -> Html msg
viewWord links { title } shownAs =
    Links.find title links
        |> Maybe.map (\route -> viewLink [ Attr.class "py-2.5" ] route shownAs)
        |> Maybe.withDefault (Html.text shownAs)


{-| For a word beside a title. Only the pill is painted, but all around it can be tapped.
-}
viewPill : Links Route -> Definition -> String -> Html msg
viewPill links { title } shownAs =
    let
        pill : Html msg
        pill =
            Html.span [ Attr.class "rounded-pill bg-control px-2 py-0.5 text-detail text-ink-soft" ] [ Html.text shownAs ]
    in
    Links.find title links
        |> Maybe.map (\route -> Html.a [ Attr.href (Route.toHref route), Attr.class "flex min-h-11 min-w-11 items-center" ] [ pill ])
        |> Maybe.withDefault pill


viewLink : List (Html.Attribute msg) -> Route -> String -> Html msg
viewLink attributes route text =
    Html.a (Attr.href (Route.toHref route) :: Attr.class "link-word" :: attributes) [ Html.text text ]
