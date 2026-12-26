module Workouts.EditPageTest exposing (suite)

import Exercises.Library as Exercises
import Expect exposing (Expectation)
import Fuzzers
import Html.Attributes
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Wiki.Links as Links
import Workouts.EditPage as Page exposing (Effect(..), Msg)
import Workouts.Library as Library
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.EditPage"
        [ Test.fuzz Fuzzers.workout "saves what you see" <|
            \workout ->
                Page.init { original = Nothing } { workout | name = " Mine " }
                    |> press "Save"
                    |> Tuple.second
                    |> Expect.equal (Save { workout | name = "Mine" })
        , Test.test "cannot be saved without a name" <|
            \() ->
                Library.heavyFives
                    |> (\workout -> Page.init { original = Nothing } { workout | name = "" })
                    |> view
                    |> Query.find [ Selector.tag "button", Selector.containing [ Selector.exactText "Save" ] ]
                    |> Query.has [ Selector.disabled True ]
        , Test.test "suggests what goes well with its blocks, and puts it where it belongs" <|
            \() ->
                Page.blank
                    |> withBlocksOf Library.heavyFives 2
                    |> pressOn (Selector.attribute (Html.Attributes.attribute "aria-label" "Add Hinge practice"))
                    |> Tuple.first
                    |> .blocks
                    |> List.map .id
                    |> Expect.equal [ "hinge-practice", "heavy-deadlifts", "burpee-engine" ]
        , Test.test "composes one workout after another, and keeps the name you typed" <|
            \() ->
                Expect.all
                    [ \() -> blank |> pressAll [ "Compose for me" ] |> shows Library.heavyFives.name Library.heavyFives
                    , \() -> blank |> pressAll [ "Compose for me", "Compose another" ] |> shows justWarmUp.name justWarmUp
                    , \() -> { blank | name = "Mine" } |> pressAll [ "Compose for me", "Compose another" ] |> shows "Mine" justWarmUp
                    ]
                    ()
        , Test.test "still composes another after a download changed the pairings of its blocks" <|
            \() ->
                blank
                    |> pressAll [ "Compose for me" ]
                    |> (\model -> { model | blocks = List.map (\block -> { block | pairings = [] }) model.blocks })
                    |> pressAll [ "Compose another" ]
                    |> shows justWarmUp.name justWarmUp
        , Test.test "takes another name after the composed blocks are gone" <|
            \() ->
                blank
                    |> pressAll [ "Compose for me", "Compose another" ]
                    |> Page.update (Page.BlocksChanged [])
                    |> Tuple.first
                    |> pressAll [ "Compose for me" ]
                    |> shows Library.heavyFives.name Library.heavyFives
        , Test.test "does not compose over blocks you chose" <|
            \() ->
                Page.blank
                    |> withBlocksOf Library.heavyFives 2
                    |> view
                    |> Query.hasNot [ Selector.text "Compose" ]
        ]


composed : List Workout
composed =
    [ Library.heavyFives, justWarmUp ]


justWarmUp : Workout
justWarmUp =
    { id = "warm-up", name = "Just the warm-up", blocks = ( Tuple.first Library.heavyFives.blocks, [] ), video = Nothing, sources = [], remix = Nothing }


blank : Page.Model
blank =
    Page.blank


pressAll : List String -> Page.Model -> Page.Model
pressAll labels model =
    List.foldl (\label -> press label >> Tuple.first) model labels


shows : String -> Workout -> Page.Model -> Expectation
shows name { blocks } model =
    ( model.name, model.blocks ) |> Expect.equal ( name, NonEmpty.toList blocks )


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
    Page.view (Links.fromNames []) { title = "New workout", composed = composed } { exercises = Exercises.all, blocks = Library.blocks } model
        |> Query.fromHtml
