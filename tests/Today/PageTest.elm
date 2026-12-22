module Today.PageTest exposing (suite)

import Exercises.Equipment as Equipment
import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Time
import Today.Day as Day
import Today.Filter exposing (TimeLimit(..))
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
        , Test.fuzz2 (Fuzz.oneOfValues [ Minutes 10, Minutes 30, AnyTime ]) (Fuzz.oneOfValues Equipment.all) "what you choose ends up in the filter" <|
            \time item ->
                [ TimeChosen time, EquipmentToggled item, CompanyChosen WithPartner ]
                    |> List.foldl Page.update Page.init
                    |> Expect.equal { time = time, equipment = [ item ], company = WithPartner }
        , Test.fuzz Fuzzers.workout "shows a workout for the company you chose" <|
            \workout ->
                Page.init
                    |> Page.update (CompanyChosen WithPartner)
                    |> view
                        (Library []
                            [ { id = "solo", workout = { workout | name = "Alone", company = Solo, movements = [] } }
                            , { id = "partner", workout = { workout | name = "Together", company = WithPartner, movements = [] } }
                            ]
                        )
                    |> Expect.all
                        [ Query.has [ Selector.text "Together" ]
                        , Query.hasNot [ Selector.text "Alone" ]
                        ]
        ]


view : Library -> Page.Model -> Query.Single Msg
view library model =
    Page.view (Day.fromTime Time.utc (Time.millisToPosix 0)) library model
        |> Query.fromHtml
