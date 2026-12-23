module Workouts.EditPageTest exposing (suite)

import Expect
import Fuzzers
import Html.Attributes
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Wiki.Links as Links
import Workouts.EditPage as Page exposing (Effect(..), Msg(..))
import Workouts.Library as Library


suite : Test
suite =
    Test.describe "Workouts.EditPage"
        [ Test.fuzz Fuzzers.workout "saves what you see" <|
            \workout ->
                Page.init { workout | name = " Mine " }
                    |> press "Save"
                    |> Tuple.second
                    |> Expect.equal (Save { workout | name = "Mine" })
        , Test.test "says what is missing, first the blocks and then the name" <|
            \() ->
                Expect.all
                    [ \() -> view Page.blank |> Query.has [ Selector.text "needs a main block" ]
                    , \() ->
                        Page.init Library.heavyFives
                            |> Page.update (NameTyped "")
                            |> Tuple.first
                            |> view
                            |> Query.has [ Selector.text "Give it a name" ]
                    ]
                    ()
        , Test.test "suggests what goes well with its blocks, and puts it where it belongs" <|
            \() ->
                Page.blank
                    |> withBlocksOf Library.heavyFives 2
                    |> pressOn (Selector.attribute (Html.Attributes.attribute "aria-label" "Add Hinge practice"))
                    |> Tuple.first
                    |> .blocks
                    |> List.map .id
                    |> Expect.equal [ "hinge-practice", "heavy-deadlifts", "burpee-engine" ]
        ]


{-| The last blocks of a workout.
-}
withBlocksOf : { a | blocks : NonEmpty block } -> Int -> { model | blocks : List block } -> { model | blocks : List block }
withBlocksOf { blocks } count model =
    { model | blocks = NonEmpty.toList blocks |> List.drop (NonEmpty.length blocks - count) }


press : String -> Page.Model -> ( Page.Model, Effect )
press label =
    pressOn (Selector.containing [ Selector.exactText label ])


pressOn : Selector -> Page.Model -> ( Page.Model, Effect )
pressOn which model =
    view model
        |> Query.find [ Selector.tag "button", which ]
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Page.update msg model)
        |> Result.withDefault ( model, NoEffect )


view : Page.Model -> Query.Single Msg
view model =
    Page.view (Links.fromNames []) { title = "Edit", canDelete = True } Library.blocks model
        |> Query.fromHtml
