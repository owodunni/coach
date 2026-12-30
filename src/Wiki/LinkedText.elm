module Wiki.LinkedText exposing (hrefOf, view, viewTitle, viewTitleOf, viewWord, viewWords)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Wiki.Article as Article
import Wiki.Glossary as Glossary
import Wiki.Links as Links exposing (Links, Piece(..))
import Wiki.Word as Word exposing (Definition)


{-| Push and pull are also what your legs or a kettlebell do, so in a text they do not lead to the zones.
-}
view : Links Route -> String -> List (Html msg)
view links text =
    [ Glossary.push, Glossary.pull ]
        |> List.foldl (Word.definition >> Article.route >> Links.without) links
        |> Links.addTo text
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


{-| For words in a row. The padding of a link makes it higher than a finger, so lines overlap a little: they are 44px apart.
-}
viewWords : Links Route -> List Definition -> Html msg
viewWords links definitions =
    Html.span [ Attr.class "flex flex-wrap justify-end gap-x-1" ]
        (List.map2
            (\definition comma ->
                Html.span [ Attr.class "-my-1 flex items-center" ] [ viewWord links definition definition.title, Html.text comma ]
            )
            definitions
            (List.repeat (List.length definitions - 1) "," ++ [ "" ])
        )


{-| For the title of a screen or a section, or the label of a field. It looks like any other title, as
the texts link the same words.
-}
viewTitle : Links Route -> Definition -> String -> Html msg
viewTitle =
    viewAlone []


{-| For a title that is the word itself.
-}
viewTitleOf : Links Route -> Definition -> Html msg
viewTitleOf links definition =
    viewTitle links definition definition.title


{-| The padding makes it easier to tap without moving anything.
-}
viewAlone : List (Html.Attribute msg) -> Links Route -> Definition -> String -> Html msg
viewAlone attributes links { title } shownAs =
    Links.find title links
        |> Maybe.map (\route -> viewLink (Attr.class "py-3.5" :: attributes) route shownAs)
        |> Maybe.withDefault (Html.text shownAs)


{-| For a drawing. There is none on the page of the word itself.
-}
hrefOf : Links Route -> Definition -> Maybe String
hrefOf links { title } =
    Links.find title links |> Maybe.map Route.toHref


viewLink : List (Html.Attribute msg) -> Route -> String -> Html msg
viewLink attributes route text =
    Html.a (Attr.href (Route.toHref route) :: attributes) [ Html.text text ]
