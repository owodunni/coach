module Wiki.LibraryTest exposing (suite)

import Expect
import Test exposing (Test)
import Wiki.Article as Article
import Wiki.Library as Library
import Wiki.Parts exposing (Name(..))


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
        ]
