module Today.PageTest exposing (suite)

import Date exposing (Date)
import Exercises.Library as Exercises
import Expect
import Html
import Pressing
import Samples
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Today.History as History exposing (History)
import Today.Page as Page
import Wiki.Links as Links
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.EarlierResults as EarlierResults
import Workouts.Filter as Filter
import Workouts.Set as Set
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.Page"
        [ Test.test "another workout is the next that fits, and round again" <|
            \() ->
                List.range 0 3
                    |> List.map (\count -> List.repeat count () |> List.foldl (\_ -> pressAnother) Page.init |> shownOf [ "A", "B", "C" ])
                    |> Expect.equal [ Just "A", Just "B", Just "C", Just "A" ]
        , Test.test "today is in the history with what you did, and without the workout of the day until you did that" <|
            \() ->
                History.none
                    |> History.recommend today (airSquatsCalled "A")
                    |> History.finish today (airSquatsCalled "B")
                    |> (\history -> viewWith history [ airSquatsCalled "A" ] Page.init)
                    |> Query.find [ Selector.tag "section", Selector.containing [ Selector.exactText "Today" ] ]
                    |> Expect.all [ Query.has [ Selector.exactText "B" ], Query.hasNot [ Selector.exactText "A" ] ]
        ]


today : Date
today =
    Date.fromRataDie 1


airSquatsCalled : String -> Workout
airSquatsCalled name =
    Samples.workout name ( airSquats, [] )


pressAnother : Page.Model -> Page.Model
pressAnother =
    pressIn [ airSquatsCalled "A", airSquatsCalled "B" ] another


pressIn : List Workout -> List Selector -> Page.Model -> Page.Model
pressIn workouts which model =
    view workouts model
        |> Pressing.press which
        |> Result.toMaybe
        |> Maybe.andThen identity
        |> Maybe.map (\msg -> Page.update msg model)
        |> Maybe.withDefault model


shownOf : List String -> Page.Model -> Maybe String
shownOf names model =
    names
        |> List.filter (\name -> view (List.map airSquatsCalled names) model |> Query.has [ Selector.exactText name ] |> (==) Expect.pass)
        |> List.head


another : List Selector
another =
    [ Pressing.called "Another workout" ]


airSquats : Block
airSquats =
    Samples.amrap 60 [ Set.reps 10 Exercises.airSquat ] |> Samples.block "Air squats" (Main Metcon)


view : List Workout -> Page.Model -> Query.Single (Maybe Page.Msg)
view =
    viewWith History.none


viewWith : History -> List Workout -> Page.Model -> Query.Single (Maybe Page.Msg)
viewWith history workouts model =
    Page.view (Links.fromNames []) today { changed = Nothing, filter = Filter.init, possible = { equipment = [], avoided = [] }, recommendations = workouts, history = history, earlier = EarlierResults.none, collection = { equipment = [], exercises = [], blocks = [], workouts = [], retired = { equipment = [], exercises = [], blocks = [], workouts = [] } }, avoided = [], viewPreference = always (Html.text ""), viewBriefing = always (Html.text ""), viewStart = always (Html.text ""), viewFilters = always (Html.text ""), toMsg = Just } model
        |> Query.fromHtml
