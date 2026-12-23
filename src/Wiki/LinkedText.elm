module Wiki.LinkedText exposing (view, viewWord)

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


viewLink : List (Html.Attribute msg) -> Route -> String -> Html msg
viewLink attributes route text =
    Html.a (Attr.href (Route.toHref route) :: Attr.class "underline decoration-1 underline-offset-4" :: attributes) [ Html.text text ]
