module Import.PageTest exposing (suite)

import Expect
import Fuzzers
import Import.Page as Page exposing (Effect(..), Msg(..))
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector


suite : Test
suite =
    Test.describe "Import.Page"
        [ Test.test "typing is what the text field sends" <|
            \() ->
                Page.view [] Page.init
                    |> Query.fromHtml
                    |> Query.find [ Selector.tag "textarea" ]
                    |> Event.simulate (Event.input "AMRAP 12")
                    |> Event.expect (TextTyped "AMRAP 12")
        , Test.test "shows the lines it did not understand" <|
            \() ->
                Page.init
                    |> Page.update (TextTyped "10 cartwheels")
                    |> Tuple.first
                    |> Page.view []
                    |> Query.fromHtml
                    |> Query.has [ Selector.text "Not understood", Selector.text "10 cartwheels" ]
        , Test.fuzz Fuzzers.workout "starts the workout it read" <|
            \workout ->
                Page.update (StartPressed workout) Page.init
                    |> Tuple.second
                    |> Expect.equal (StartClock workout)
        ]
