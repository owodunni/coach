module Today.PageTest exposing (suite)

import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Time
import Today.Day as Day
import Today.Page as Page exposing (Msg(..))
import Workouts.Library exposing (Library)
import Workouts.Workout exposing (Company(..))


suite : Test
suite =
    Test.describe "Today.Page"
        [ Test.test "says so when no workout fits" <|
            \() ->
                view (Library [] []) Page.init
                    |> Query.has [ Selector.text "No workout fits" ]
        , Test.fuzz (Fuzz.oneOfValues [ ( "Just me", Solo ), ( "With a partner", WithPartner ) ]) "the company you tap is the one chosen" <|
            \( label, company ) ->
                view (Library [] []) Page.init
                    |> Query.find [ Selector.tag "button", Selector.containing [ Selector.exactText label ] ]
                    |> Event.simulate Event.click
                    |> Event.expect (CompanyChosen company)
        , Test.fuzz Fuzzers.workout "a chosen filter shows workouts for that company" <|
            \workout ->
                Page.init
                    |> Page.update (CompanyChosen workout.company)
                    |> .company
                    |> Expect.equal workout.company
        ]


view : Library -> Page.Model -> Query.Single Msg
view library model =
    Page.view (Day.fromTime Time.utc (Time.millisToPosix 0)) library model
        |> Query.fromHtml
