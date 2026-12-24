module Timer.PageTest exposing (suite)

import Expect
import Fuzzers
import Html.Attributes as Attr
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Timer.Format exposing (Format(..))
import Timer.Page as Page exposing (Effect(..), Msg(..))
import Wiki.Links as Links


suite : Test
suite =
    Test.describe "Timer.Page"
        [ Test.fuzz Fuzzers.format "starts the clock that was set" <|
            \format ->
                Page.init
                    |> Page.update (FormatSet format)
                    |> Tuple.first
                    |> Page.update StartPressed
                    |> Tuple.second
                    |> Expect.equal (StartClock format)
        , Test.test "cannot go below one round" <|
            \() ->
                Page.view (Links.fromNames []) (Emom { rounds = 1, everySeconds = 60 })
                    |> Query.fromHtml
                    |> Query.find [ Selector.attribute (Attr.attribute "aria-label" "Rounds") ]
                    |> Query.find [ Selector.attribute (Attr.attribute "aria-label" "Less") ]
                    |> Query.has [ Selector.disabled True ]
        ]
