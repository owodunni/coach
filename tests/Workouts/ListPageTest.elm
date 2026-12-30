module Workouts.ListPageTest exposing (suite)

import Distinct
import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import Html
import Id exposing (ExerciseId)
import Preferences.Preference as Preference exposing (Preference(..), Preferences)
import Pressing
import Test exposing (Test)
import Test.Html.Query as Query
import Wiki.Links as Links
import Workouts.Attempt as Attempt
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Library as Library
import Workouts.ListPage as Page exposing (Effect(..))
import Workouts.Listed as Listed exposing (Listed)
import Workouts.Workout as Workout


suite : Test
suite =
    Test.describe "Workouts.ListPage"
        [ Test.fuzz3 Fuzzers.filter (Fuzz.listOfLengthBetween 0 4 Fuzzers.exercise) (Fuzz.oneOfValues [ "", "burpee", "amrap" ]) "shows what fits both the filter and the search, with substitutes you do not avoid only where it takes them" <|
            \filter exercises text ->
                let
                    avoided : List ExerciseId
                    avoided =
                        List.map .id exercises

                    fitting : List Listed
                    fitting =
                        Listed.fitting { filter = filter, avoided = avoided, exercises = Exercises.all } listed

                    ( asPrescribed, withSubstitutes ) =
                        List.partition (\each -> List.member each listed) fitting
                in
                Expect.all
                    [ \_ -> asPrescribed |> Expect.equal (List.filter (.workout >> Filter.matches filter) listed)
                    , \_ -> List.filter (.workout >> Filter.matches filter >> not) withSubstitutes |> Expect.equal []
                    , \_ ->
                        List.concatMap (.workout >> Workout.changes) withSubstitutes
                            |> List.filterMap (Tuple.second >> Tuple.second >> Attempt.substituteIn)
                            |> List.filter (\{ id } -> List.member id avoided)
                            |> Expect.equal []
                    , \_ -> Page.found Preference.none { all = listed, fitting = fitting } (searching text) |> Expect.equal (Listed.matches text fitting)
                    ]
                    ()
        , Test.fuzz (Fuzz.listOfLength 3 (Fuzz.oneOfValues (List.map .workout listed))) "favourites are on top of the whole list, which has each workout once, and are all that their chip shows" <|
            \workouts ->
                let
                    preferences : Preferences
                    preferences =
                        workouts
                            |> Distinct.byId
                            |> List.map (.id >> Preference.forWorkout)
                            |> List.foldl (\subject -> Preference.toggle subject Favourite) Preference.none

                    starred : List Listed
                    starred =
                        List.filter (\{ workout } -> List.member workout workouts) listed

                    shownWith : Page.Model -> { onTop : Maybe (List Listed), list : List Listed }
                    shownWith model =
                        let
                            list : List Listed
                            list =
                                Page.found preferences unfiltered model
                        in
                        { onTop = Preference.favouritesOnTop { search = model.search, among = model.among } (\{ workout } -> Preference.chosenFor (Preference.forWorkout workout.id) preferences) list
                        , list = list
                        }

                    everything : Page.Model
                    everything =
                        searching ""
                in
                List.map shownWith [ everything, { everything | among = Just Favourite }, searching "e" ]
                    |> Expect.equal
                        [ { onTop = Just starred, list = listed }
                        , { onTop = Nothing, list = starred }
                        , { onTop = Nothing, list = Listed.matches "e" listed }
                        ]
        , Test.test "shows all that you avoid, also what does not fit the filter" <|
            \() ->
                let
                    preferences : Preferences
                    preferences =
                        List.map (.workout >> .id >> Preference.forWorkout) listed
                            |> List.foldl (\subject -> Preference.toggle subject Avoided) Preference.none
                in
                Page.found preferences { all = listed, fitting = [] } Page.showAvoided
                    |> Expect.equal listed
        , Test.test "picks one of the workouts shown" <|
            \() ->
                press "Pick one for me" "fran"
                    |> Result.map Tuple.second
                    |> Expect.equal
                        (case Page.found Preference.none unfiltered (searching "fran") |> List.map .workout of
                            first :: others ->
                                Ok (OpenOneOf ( first, others ))

                            [] ->
                                Err "Fran is gone"
                        )
        ]


press : String -> String -> Result String ( Page.Model, Effect )
press label text =
    view Nothing text
        |> Pressing.press [ Pressing.called label ]
        |> Result.map (\msg -> Page.update msg Page.init)


searching : String -> Page.Model
searching text =
    { search = text, among = Nothing, rowsDrawn = 50 }


unfiltered : Page.Workouts
unfiltered =
    { all = listed, fitting = listed }


listed : List Listed
listed =
    List.map Listed.from Library.all


view : Maybe Filter -> String -> Query.Single Page.Msg
view filter text =
    Page.view (Links.fromNames []) { equipment = Equipment.all, filter = filter, workouts = unfiltered, preferences = Preference.none, viewFilters = Html.text "", toMsg = identity } (searching text)
        |> Query.fromHtml
