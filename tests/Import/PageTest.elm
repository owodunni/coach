module Import.PageTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Expect
import Import.Page as Page exposing (Effect(..), Msg(..))
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Timer.Format exposing (Format(..))
import Workouts.Workout exposing (Company(..))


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
        , Test.test "starts the workout it read" <|
            \() ->
                Page.view [ burpees ] { text = "AMRAP 12\n10 burpees" }
                    |> Query.fromHtml
                    |> Query.find [ Selector.tag "button" ]
                    |> Event.simulate Event.click
                    |> Event.toResult
                    |> Result.map (\msg -> Page.update msg Page.init |> Tuple.second)
                    |> Expect.equal
                        (Ok
                            (StartClock
                                { name = "Imported workout"
                                , company = Solo
                                , format = Amrap { seconds = 720 }
                                , movements = [ { dose = "10", exercise = burpees } ]
                                }
                            )
                        )
        ]


burpees : Exercise
burpees =
    { id = "burpee", name = "Burpees", aliases = [], equipment = [], summary = "", steps = [] }
