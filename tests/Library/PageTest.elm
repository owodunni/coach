module Library.PageTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Html.Attributes
import Library.Entry as Entry
import Library.Page as Page
import Preferences.Preference as Preference
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import UI.Sheet as Sheet
import Wiki.Library
import Wiki.Links as Links


suite : Test
suite =
    Test.describe "Library.Page"
        [ Test.test "the box of a group checks all of it, and then none" <|
            \() ->
                [ Page.init, pressAll Page.init, pressAll (pressAll Page.init) ]
                    |> List.map (boxOfGroup >> Query.has [ attribute "aria-checked" "true" ] >> (==) Expect.pass)
                    |> Expect.equal [ False, True, False ]
        ]


pressAll : Page.Model -> Page.Model
pressAll model =
    boxOfGroup model
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Page.update msg model |> Tuple.first)
        |> Result.withDefault model


boxOfGroup : Page.Model -> Query.Single Page.Msg
boxOfGroup =
    Page.viewFilterSheet Sheet.OverScreen (Links.fromNames []) (Entry.all Exercises.all Wiki.Library.contents) Preference.none
        >> Query.fromHtml
        >> Query.find [ attribute "aria-label" "All free weights" ]


attribute : String -> String -> Selector
attribute name value =
    Selector.attribute (Html.Attributes.attribute name value)
