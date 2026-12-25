module Wiki.LinkedText exposing (view, viewTitle, viewWord)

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
                        viewLink [ Attr.class "link-word" ] route mention
            )


{-| For a word in a line of text, whatever it says.
-}
viewWord : Links Route -> Definition -> String -> Html msg
viewWord =
    viewAlone [ Attr.class "link-word" ]


{-| For the title of a screen or a section, or the label of a field. It looks like any other title, as
the texts link the same words.
-}
viewTitle : Links Route -> Definition -> String -> Html msg
viewTitle =
    viewAlone []


{-| The padding makes it easier to tap without moving anything.
-}
viewAlone : List (Html.Attribute msg) -> Links Route -> Definition -> String -> Html msg
viewAlone attributes links { title } shownAs =
    Links.find title links
        |> Maybe.map (\route -> viewLink (Attr.class "py-3.5" :: attributes) route shownAs)
        |> Maybe.withDefault (Html.text shownAs)


viewLink : List (Html.Attribute msg) -> Route -> String -> Html msg
viewLink attributes route text =
    Html.a (Attr.href (Route.toHref route) :: attributes) [ Html.text text ]
