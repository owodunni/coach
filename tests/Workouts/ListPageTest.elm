module Workouts.ListPageTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Fuzzers
import Html.Attributes
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Wiki.Links as Links
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..), init)
import Workouts.Library as Library
import Workouts.ListPage as Page exposing (Effect(..))


suite : Test
suite =
    Test.describe "Workouts.ListPage"
        [ Test.fuzz Fuzzers.workouts "without a filter or a search, shows every workout" <|
            \workouts ->
                Page.found Nothing workouts Page.init
                    |> Expect.equal workouts
        , Test.fuzz2 Fuzzers.filter (Fuzz.oneOfValues [ "", "burpee", "amrap" ]) "shows what fits both the filter and the search" <|
            \filter text ->
                Page.found (Just filter) Library.all (searching text)
                    |> Expect.equal
                        (Page.found Nothing Library.all (searching text) |> List.filter (Filter.matches filter))
        , Test.test "picks one of the workouts shown" <|
            \() ->
                press "Pick one for me" "fran"
                    |> Result.map Tuple.second
                    |> Expect.equal
                        (case Page.found Nothing Library.all (searching "fran") of
                            first :: others ->
                                Ok (OpenOneOf ( first, others ))

                            [] ->
                                Err "Fran is gone"
                        )
        , Test.fuzz (Fuzz.oneOfValues [ ( Nothing, "xyz", "No workout matches your search." ), ( Just tooShort, "", "No workout fits." ), ( Just tooShort, "fran", "No workout matches both" ) ]) "says why there is nothing to see, and offers no pick" <|
            \( filter, text, message ) ->
                view filter text
                    |> Expect.all
                        [ Query.has [ Selector.text message ]
                        , Query.findAll [ Selector.attribute (Html.Attributes.attribute "aria-label" "Pick one for me") ] >> Query.count (Expect.equal 0)
                        ]
        , Test.test "sums up the filter, and can clear it" <|
            \() ->
                view (Just init) ""
                    |> Expect.all
                        [ Query.has [ Selector.text "workouts · Any time · No equipment · Just me" ]
                        , Query.find [ Selector.tag "button", Selector.containing [ Selector.text "Show all" ] ]
                            >> Event.simulate Event.click
                            >> Event.toResult
                            >> Result.map (\msg -> Page.update msg Page.init |> Tuple.second)
                            >> Expect.equal (Ok ClearFilter)
                        ]
        ]


tooShort : Filter
tooShort =
    { init | time = Minutes 1 }


press : String -> String -> Result String ( Page.Model, Effect )
press label text =
    view Nothing text
        |> Query.find [ Selector.tag "button", Selector.attribute (Html.Attributes.attribute "aria-label" label) ]
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Page.update msg Page.init)


searching : String -> Page.Model
searching text =
    { search = text }


view : Maybe Filter -> String -> Query.Single Page.Msg
view filter text =
    Page.view (Links.fromNames []) Equipment.all filter Library.all (searching text)
        |> Query.fromHtml
