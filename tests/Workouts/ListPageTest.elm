module Workouts.ListPageTest exposing (suite)

import Distinct
import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Fuzzers
import Html
import Preferences.Preference as Preference exposing (Preference(..), Preferences)
import Pressing
import Test exposing (Test)
import Test.Html.Query as Query
import Wiki.Links as Links
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Library as Library
import Workouts.ListPage as Page exposing (Effect(..))
import Workouts.Listed as Listed exposing (Listed)


suite : Test
suite =
    Test.describe "Workouts.ListPage"
        [ Test.fuzz2 Fuzzers.filter (Fuzz.oneOfValues [ "", "burpee", "amrap" ]) "shows what fits both the filter and the search" <|
            \filter text ->
                Page.found Preference.none (Just filter) listed (searching text)
                    |> Expect.equal
                        (Page.found Preference.none Nothing listed (searching text) |> List.filter (.workout >> Filter.matches filter))
        , Test.fuzz (Fuzz.listOfLength 3 (Fuzz.oneOfValues (List.map .workout listed))) "favourites come first, without losing a workout, and are all that their chip shows" <|
            \workouts ->
                let
                    preferences : Preferences
                    preferences =
                        workouts
                            |> Distinct.byId
                            |> List.filterMap (.id >> Preference.forWorkout)
                            |> List.foldl (\subject -> Preference.toggle subject Favourite) Preference.none

                    starred : List Listed
                    starred =
                        List.filter (\{ workout } -> List.member workout workouts) listed

                    foundWith : Page.Model -> List Listed
                    foundWith =
                        Page.found preferences Nothing listed

                    everything : Page.Model
                    everything =
                        searching ""
                in
                ( foundWith everything, foundWith { everything | among = Just Favourite } )
                    |> Expect.equal ( starred ++ List.filter (\each -> not (List.member each starred)) listed, starred )
        , Test.fuzz Fuzzers.filter "shows all that you avoid, also what does not fit the filter" <|
            \filter ->
                let
                    preferences : Preferences
                    preferences =
                        List.filterMap (.workout >> .id >> Preference.forWorkout) listed
                            |> List.foldl (\subject -> Preference.toggle subject Avoided) Preference.none
                in
                Page.found preferences (Just filter) listed Page.showAvoided
                    |> Expect.equal listed
        , Test.test "picks one of the workouts shown" <|
            \() ->
                press "Pick one for me" "fran"
                    |> Result.map Tuple.second
                    |> Expect.equal
                        (case Page.found Preference.none Nothing listed (searching "fran") |> List.map .workout of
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


listed : List Listed
listed =
    List.map Listed.from Library.all


view : Maybe Filter -> String -> Query.Single Page.Msg
view filter text =
    Page.view (Links.fromNames []) { equipment = Equipment.all, filter = filter, workouts = listed, preferences = Preference.none, viewFilters = Html.text "", toMsg = identity } (searching text)
        |> Query.fromHtml
