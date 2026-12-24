module Workouts.PageTest exposing (suite)

import Expect
import Fuzz
import Fuzzers
import Html.Attributes as Attr
import NonEmpty
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Wiki.Links as Links
import Workouts.Attempt as Attempt
import Workouts.Library
import Workouts.Page as Page exposing (Effect(..), Model, Msg)
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Page"
        [ Test.fuzz Fuzzers.workout "a workout starts as prescribed, block by block" <|
            \workout ->
                Page.init
                    |> press "Start the clock" workout
                    |> Tuple.second
                    |> Expect.equal (StartClock (Workout.blocks workout |> NonEmpty.map (Attempt.start (\_ -> Nothing))))
        , Test.test "says that one block is Rx, but only counts several" <|
            \() ->
                Expect.all
                    [ \_ -> view cindy Page.init |> Query.has [ Selector.text " as prescribed" ]
                    , \_ -> view heavyFives Page.init |> Query.has [ Selector.text "All 4 blocks " ]
                    , \_ -> view heavyFives Page.init |> Query.hasNot [ Selector.text " as prescribed" ]
                    , \_ -> withPushUpsOnYourKnees heavyFives |> view heavyFives |> Query.has [ Selector.text "1 of 4 blocks " ]
                    ]
                    ()
        , Test.fuzz (Fuzz.oneOfValues Workouts.Library.all) "a change in one workout leaves the others as they were" <|
            \workout ->
                if workout.id == cindy.id then
                    Expect.pass

                else
                    withPushUpsOnYourKnees cindy
                        |> press "Start the clock" workout
                        |> Tuple.second
                        |> Expect.equal (press "Start the clock" workout Page.init |> Tuple.second)
        , Test.test "leaving closes the sheet and keeps your changes" <|
            \() ->
                Page.init
                    |> pressAll [ "Change", "On your knees" ] cindy
                    |> Page.leave
                    |> view cindy
                    |> Expect.all
                        [ Query.hasNot [ dialog ]
                        , Query.has [ Selector.text " with your changes" ]
                        ]
        , Test.test "Done and tapping beside the sheet both close it" <|
            \() ->
                Expect.all
                    [ \_ -> Page.init |> pressAll [ "Change" ] cindy |> view cindy |> Query.has [ dialog ]
                    , \_ -> Page.init |> pressAll [ "Change", "Done" ] cindy |> Expect.equal Page.init
                    , \_ -> Page.init |> pressAll [ "Change" ] cindy |> pressButton cindy [ Selector.attribute (Attr.attribute "aria-label" "Close") ] |> Tuple.first |> Expect.equal Page.init
                    ]
                    ()
        ]


dialog : Selector
dialog =
    Selector.attribute (Attr.attribute "role" "dialog")


cindy : Workout
cindy =
    Workouts.Library.find "cindy" |> Maybe.withDefault heavyFives


heavyFives : Workout
heavyFives =
    Workouts.Library.heavyFives


withPushUpsOnYourKnees : Workout -> Model
withPushUpsOnYourKnees workout =
    pressAll [ "Change", "On your knees", "Done" ] workout Page.init


pressAll : List String -> Workout -> Model -> Model
pressAll labels workout model =
    List.foldl (\label -> press label workout >> Tuple.first) model labels


press : String -> Workout -> Model -> ( Model, Effect )
press label workout =
    pressButton workout [ Selector.containing [ Selector.exactText label ] ]


pressButton : Workout -> List Selector -> Model -> ( Model, Effect )
pressButton workout which model =
    view workout model
        |> Query.find (Selector.tag "button" :: which)
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Page.update msg model)
        |> Result.withDefault ( model, NoEffect )


view : Workout -> Model -> Query.Single Msg
view workout model =
    Page.viewBriefing (Links.fromNames []) workout model
        |> Query.fromHtml
