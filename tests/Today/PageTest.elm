module Today.PageTest exposing (suite)

import Date
import Exercises.Equipment as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Timer.Format exposing (Format(..))
import Today.Filter exposing (TimeLimit(..))
import Today.Page as Page exposing (Msg(..))
import Wiki.Links as Links
import Workouts.Block exposing (MainBlock, MainKind(..))
import Workouts.Set as Set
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
        , Test.fuzz Fuzzers.workout "shows a workout for the company you chose" <|
            \workout ->
                let
                    withoutEquipment : Workout
                    withoutEquipment =
                        { workout | warmUp = Nothing, mainBlocks = ( airSquats, [] ) }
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
        , Test.fuzz Fuzzers.workout "says which exercise belongs to which round" <|
            \workout ->
                Page.init
                    |> view [ { workout | company = Solo, warmUp = Nothing, mainBlocks = ( alternating, [] ) } ]
                    |> Query.has [ Selector.text "Round 1", Selector.text "Round 2" ]
        ]


alternating : MainBlock
alternating =
    { skillBlocks = []
    , kind = Metcon
    , prescription =
        { format = Emom { rounds = 10, everySeconds = 60 }
        , rounds = ( ( Set.reps 10 Exercises.airSquat, [] ), [ ( Set.reps 10 Exercises.burpee, [] ) ] )
        }
    }


airSquats : MainBlock
airSquats =
    { skillBlocks = []
    , kind = Metcon
    , prescription = { format = Amrap { seconds = 60 }, rounds = ( ( Set.reps 10 Exercises.airSquat, [] ), [] ) }
    }


view : List Workout -> Page.Model -> Query.Single Msg
view workouts model =
    Page.view (Links.fromNames []) (Date.fromRataDie 1) workouts model
        |> Query.fromHtml
