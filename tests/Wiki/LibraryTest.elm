module Wiki.LibraryTest exposing (suite)

import Exercises.EquipmentLibrary
import Exercises.Library
import Expect
import Id exposing (ArticleId)
import Test exposing (Test)
import Wiki.Article as Article exposing (Article)
import Wiki.Examples as Examples
import Wiki.Library as Library
import Wiki.Links as Links exposing (Links, Piece(..))
import Wiki.Parts exposing (Name(..))
import Wiki.Word as Word


suite : Test
suite =
    Test.describe "Wiki.Library"
        [ Test.test "finds every article by its own id" <|
            \() ->
                Library.all
                    |> List.filterMap (.id >> Library.find)
                    |> Expect.equal Library.all
        , Test.test "every word an article mentions has an article" <|
            \() ->
                Library.all
                    |> List.concatMap .parts
                    |> List.filterMap
                        (\{ name } ->
                            case name of
                                Defined definition ->
                                    Just definition

                                Plain _ ->
                                    Nothing
                        )
                    |> List.filter (\definition -> (Library.find (Article.idOf definition) |> Maybe.map .definition) /= Just definition)
                    |> Expect.equal []
        , Test.test "every step on the introduction's paths leads to a part of the word before" <|
            \() ->
                Examples.introduction.paths
                    |> List.concatMap (\path -> List.map2 Tuple.pair path (List.drop 1 path))
                    |> List.filter
                        (\( before, after ) ->
                            (Library.find (Article.idOf before) |> Maybe.map (Article.mentions after)) /= Just True
                        )
                    |> Expect.equal []
        , Test.test "no two pages go by the same name, so that a link cannot lead to the wrong one" <|
            \() ->
                let
                    names : List String
                    names =
                        List.concat
                            [ List.map (.definition >> .title) Library.all
                            , List.map .name Exercises.Library.all
                            , List.map .name Exercises.EquipmentLibrary.all
                            ]
                in
                names
                    |> List.filter (\name -> List.length (List.filter ((==) name) names) > 1)
                    |> Expect.equal []
        , Test.test "every article leads to another, and another leads to it" <|
            \() ->
                Library.all
                    |> List.filter
                        (\{ id } ->
                            List.all (\( from, _ ) -> from /= id) linked || List.all (\( _, to ) -> to /= id) linked
                        )
                    |> List.map .id
                    |> Expect.equal []
        ]


linked : List ( ArticleId, ArticleId )
linked =
    Library.all
        |> List.concatMap (\article -> linksFrom article |> List.map (Tuple.pair article.id))
        |> List.filter (\( from, to ) -> from /= to)


linksFrom : Article -> List ArticleId
linksFrom { definition } =
    let
        links : Links ArticleId
        links =
            Library.all |> List.map (\article -> ( article.definition.title, article.id )) |> Links.fromNames
    in
    (definition.summary :: List.concatMap Word.paragraphs definition.details)
        |> List.concatMap (\text -> Links.addTo text links)
        |> List.filterMap
            (\piece ->
                case piece of
                    Link _ id ->
                        Just id

                    Text _ ->
                        Nothing
            )
