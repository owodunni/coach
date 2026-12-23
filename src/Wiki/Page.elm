module Wiki.Page exposing (viewArticle, viewList)

import Html exposing (Html)
import Html.Attributes as Attr
import Route
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Article as Article exposing (Article, Section)
import Wiki.Parts exposing (Name(..), Part, Quantity(..))
import Wiki.Word exposing (Definition)


viewList : List Section -> Html msg
viewList sections =
    Screen.view "Wiki"
        (Html.p [] [ Html.text "The words of training, and what each one means here." ]
            :: List.map (\{ title, articles } -> viewSection title (viewLinks articles)) sections
        )


viewLinks : List Article -> Html msg
viewLinks =
    List.map (\{ definition } -> { title = definition.title, detail = definition.summary, href = hrefOf definition })
        >> RowList.links


viewArticle : List Article -> Article -> Html msg
viewArticle all { definition, parts } =
    let
        ( alternatives, others ) =
            List.partition (\{ quantity } -> quantity == Alternative) parts
    in
    Screen.view definition.title
        (List.map (\text -> Html.p [] [ Html.text text ]) (definition.summary :: definition.details)
            ++ [ viewUnlessEmpty "What it has" viewParts others
               , viewUnlessEmpty "One of these" viewParts alternatives
               , viewUnlessEmpty "Where it is used" viewLinks (List.filter (Article.mentions definition) all)
               ]
        )


viewUnlessEmpty : String -> (List a -> Html msg) -> List a -> Html msg
viewUnlessEmpty title viewItems items =
    if List.isEmpty items then
        Html.text ""

    else
        viewSection title (viewItems items)


viewSection : String -> Html msg -> Html msg
viewSection title content =
    Html.section [ Attr.class "flex flex-col gap-3" ]
        [ Html.h2 [ Attr.class "text-xl font-bold" ] [ Html.text title ]
        , content
        ]


viewParts : List Part -> Html msg
viewParts =
    List.map
        (\{ name, quantity } ->
            case name of
                Defined definition ->
                    { title = definition.title ++ quantityName quantity, detail = definition.summary, href = Just (hrefOf definition) }

                Plain title ->
                    { title = title ++ quantityName quantity, detail = "", href = Nothing }
        )
        >> RowList.optionalLinks


hrefOf : Definition -> String
hrefOf definition =
    Route.toHref (Route.Article (Article.idOf definition))


quantityName : Quantity -> String
quantityName quantity =
    case quantity of
        One ->
            ""

        Optional ->
            ", if any"

        OneOrMore ->
            ", one or more"

        AnyNumber ->
            ", any number"

        HowMany ->
            ", how many"

        HowLong ->
            ", how long"

        Alternative ->
            ""
