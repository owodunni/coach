module Workouts.ListPageTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Fuzzers
import Html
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
                Page.found (Just filter) listed (searching text)
                    |> Expect.equal
                        (Page.found Nothing listed (searching text) |> List.filter (.workout >> Filter.matches filter))
        , Test.test "picks one of the workouts shown" <|
            \() ->
                press "Pick one for me" "fran"
                    |> Result.map Tuple.second
                    |> Expect.equal
                        (case Page.found Nothing listed (searching "fran") |> List.map .workout of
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
    { search = text, rowsDrawn = 50 }


listed : List Listed
listed =
    List.map Listed.from Library.all


view : Maybe Filter -> String -> Query.Single Page.Msg
view filter text =
    Page.view (Links.fromNames []) { equipment = Equipment.all, filter = filter, workouts = listed, viewFilters = Html.text "", toMsg = identity } (searching text)
        |> Query.fromHtml
