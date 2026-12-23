module Today.PageTest exposing (suite)

import Date
import Exercises.Equipment as Equipment
import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Today.Filter exposing (TimeLimit(..))
import Today.Page as Page exposing (Msg(..))
import Workouts.Workout exposing (Company(..), Workout)


suite : Test
suite =
    Test.describe "Today.Page"
        [ Test.test "says so when no workout fits" <|
            \() ->
                view [] Page.init
                    |> Query.has [ Selector.text "No workout fits" ]
        , Test.fuzz (Fuzz.oneOfValues [ ( "Just me", Solo ), ( "With a partner", WithPartner ) ]) "the company you tap is the one chosen" <|
            \( label, company ) ->
                view [] Page.init
                    |> Query.find [ Selector.tag "button", Selector.containing [ Selector.exactText label ] ]
                    |> Event.simulate Event.click
                    |> Event.expect (CompanyChosen company)
        , Test.fuzz2 (Fuzz.oneOfValues [ Minutes 10, Minutes 30, AnyTime ]) (Fuzz.oneOfValues Equipment.all) "what you choose ends up in the filter" <|
            \time item ->
                [ TimeChosen time, EquipmentToggled item, CompanyChosen WithPartner ]
                    |> List.foldl Page.update Page.init
                    |> Expect.equal { time = time, equipment = [ item ], company = WithPartner }
        , Test.fuzz2 Fuzzers.workout Fuzzers.part "shows a workout for the company you chose" <|
            \workout part ->
                let
                    withoutEquipment : Workout
                    withoutEquipment =
                        { workout | parts = ( { part | movements = [] }, [] ) }
                in
                Page.init
                    |> Page.update (CompanyChosen WithPartner)
                    |> view
                        [ { withoutEquipment | name = "Alone", company = Solo }
                        , { withoutEquipment | name = "Together", company = WithPartner }
                        ]
                    |> Expect.all
                        [ Query.has [ Selector.text "Together" ]
                        , Query.hasNot [ Selector.text "Alone" ]
                        ]
        ]


view : List Workout -> Page.Model -> Query.Single Msg
view workouts model =
    Page.view (Date.fromRataDie 1) workouts model
        |> Query.fromHtml
