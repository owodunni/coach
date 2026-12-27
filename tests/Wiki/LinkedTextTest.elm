module Wiki.LinkedTextTest exposing (suite)

import Expect
import Html
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Wiki.Contents as Contents
import Wiki.Library
import Wiki.LinkedText as LinkedText


suite : Test
suite =
    Test.describe "Wiki.LinkedText"
        [ Test.test "a text can say push and pull without a link to the zones, beside one to a muscle" <|
            \() ->
                LinkedText.view (Contents.links Wiki.Library.contents) "Push with your legs and pull with your glutes."
                    |> Html.div []
                    |> Query.fromHtml
                    |> Query.findAll [ Selector.tag "a" ]
                    |> Query.count (Expect.equal 1)
        ]
