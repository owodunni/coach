module Profile.PageTest exposing (suite)

import Date
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Html exposing (Html)
import Preferences.Preference as Preference
import Profile.Page as Page
import Samples
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Time
import Wiki.Links as Links
import Workouts.Attempt exposing (Attempt, Change(..))
import Workouts.Block as Block exposing (Kind(..), MainKind(..))
import Workouts.Results as Results exposing (Results)
import Workouts.Score exposing (Score(..))
import Workouts.Set as Set


suite : Test
suite =
    Test.describe "Profile.Page"
        [ Test.test "shows what you trained in seven days with today, with your changes, but not a block you hardly began" <|
            \() ->
                Results.none
                    |> did 0 (attempt Exercises.pushUp) Completed
                    |> did 1 (attempt Exercises.pullUp) (StoppedEarly { seconds = 119, rounds = 0 })
                    |> did 6 (swapped Exercises.pullUp Exercises.airSquat) Completed
                    |> did 7 (attempt Exercises.run) Completed
                    |> view
                    |> Query.fromHtml
                    |> Expect.all
                        (List.map (\zone -> Query.has [ Selector.exactText zone ]) [ "Thighs", "Push", "Core" ]
                            ++ List.map (\zone -> Query.hasNot [ Selector.exactText zone ]) [ "Pull", "Lower legs" ]
                        )
        ]


view : Results -> Html ()
view results =
    Page.view (Links.fromNames [])
        { date = Date.fromRataDie today
        , collection =
            { equipment = []
            , exercises = Exercises.all
            , blocks = []
            , workouts = []
            , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
            }
        , results = results
        , equipment = []
        , preferences = Preference.none
        , onShowExercises = always ()
        }


did : Int -> Attempt -> Score -> Results -> Results
did daysAgo attempted score =
    Results.save (Date.fromRataDie (today - daysAgo))
        { startedAt = Time.millisToPosix daysAgo
        , workout = Samples.cindy
        , result = { attempt = attempted, score = score }
        , splits = []
        }


swapped : Exercise -> Exercise -> Attempt
swapped exercise substitute =
    let
        prescribed : Attempt
        prescribed =
            attempt exercise
    in
    { prescribed | changes = [ ( exercise, SubstituteWith 1 substitute ) ] }


attempt : Exercise -> Attempt
attempt exercise =
    Samples.attempt (Block.unnamed (Main Metcon) (Samples.amrap 600 [ Set.reps 10 exercise ]))


today : Int
today =
    739000
