module Today.PageTest exposing (suite)

import Date
import Exercises.Library as Exercises
import Expect
import Html
import Pressing
import Samples
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Today.History as History
import Today.Page as Page
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import Wiki.Links as Links
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Favourites as Favourites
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
                    |> Expect.equal [ Just "B", Just "C", Just "A", Just "B" ]
        ]


pressAnother : Page.Model -> Page.Model
pressAnother =
    pressIn [ Samples.workout "A" ( airSquats, [] ), Samples.workout "B" ( airSquats, [] ) ] another


pressIn : List Workout -> List Selector -> Page.Model -> Page.Model
pressIn workouts which model =
    view workouts model
        |> Pressing.press which
        |> Result.map (\msg -> Page.update msg model)
        |> Result.withDefault model


shownOf : List String -> Page.Model -> Maybe String
shownOf names model =
    names
        |> List.filter (\name -> view (List.map (\each -> Samples.workout each ( airSquats, [] )) names) model |> Query.has [ Selector.exactText name ] |> (==) Expect.pass)
        |> List.head


another : List Selector
another =
    [ Pressing.called "Another workout" ]


airSquats : Block
airSquats =
    Samples.amrap 60 [ Set.reps 10 Exercises.airSquat ] |> Samples.block "Air squats" (Main Metcon)


view : List Workout -> Page.Model -> Query.Single Page.Msg
view workouts model =
    Page.view (Links.fromNames []) (Date.fromRataDie 1) { changed = Nothing, filter = Filter.init, recommendations = WorkoutOfTheDay.recommendations (Date.fromRataDie 1) Nothing Favourites.none workouts, history = History.none, collection = { equipment = [], exercises = [], blocks = [], workouts = [], retired = { equipment = [], exercises = [], blocks = [], workouts = [] } }, viewBriefing = always (Html.text ""), viewStart = always (Html.text ""), viewFilters = always (Html.text ""), toMsg = identity } model
        |> Query.fromHtml
