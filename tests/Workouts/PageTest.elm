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
import Workouts.Prescription as Prescription
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Page"
        [ Test.fuzz Fuzzers.workout "a workout starts as prescribed, block by block" <|
            \workout ->
                Page.init
                    |> press "Start the clock" workout
                    |> Tuple.second
                    |> Expect.equal (StartClock (workout.blocks |> NonEmpty.map (Attempt.start (\_ -> Nothing))))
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
        , Test.test "a change that is no longer offered is gone" <|
            \() ->
                let
                    withoutScalings : Workout
                    withoutScalings =
                        { cindy | blocks = NonEmpty.map (\block -> { block | prescription = Prescription.mapSets (\({ exercise } as set) -> { set | exercise = { exercise | scalings = [] } }) block.prescription }) cindy.blocks }
                in
                withPushUpsOnYourKnees cindy
                    |> view withoutScalings
                    |> Query.has [ Selector.text " as prescribed" ]
        , Test.test "Change asks for the sheet, and Done and tapping beside it to close it" <|
            \() ->
                Expect.all
                    [ \_ -> Page.init |> press "Change" cindy |> Expect.equal ( Page.init, OpenSheet )
                    , \_ -> Page.init |> pressInSheet cindy (labelled "Done") |> Expect.equal ( Page.init, CloseSheet )
                    , \_ -> Page.init |> pressInSheet cindy (Selector.attribute (Attr.attribute "aria-label" "Close")) |> Expect.equal ( Page.init, CloseSheet )
                    ]
                    ()
        ]


cindy : Workout
cindy =
    Workouts.Library.all |> List.filter (.id >> (==) "cindy") |> List.head |> Maybe.withDefault heavyFives


heavyFives : Workout
heavyFives =
    Workouts.Library.heavyFives


withPushUpsOnYourKnees : Workout -> Model
withPushUpsOnYourKnees workout =
    pressInSheet workout (labelled "On your knees") Page.init |> Tuple.first


press : String -> Workout -> Model -> ( Model, Effect )
press label workout model =
    pressIn (view workout model) (labelled label) model


pressInSheet : Workout -> Selector -> Model -> ( Model, Effect )
pressInSheet workout which model =
    pressIn (Page.viewSheet (Links.fromNames []) workout model |> Query.fromHtml) which model


pressIn : Query.Single Msg -> Selector -> Model -> ( Model, Effect )
pressIn shown which model =
    shown
        |> Query.find [ Selector.tag "button", which ]
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Page.update msg model)
        |> Result.withDefault ( model, NoEffect )


labelled : String -> Selector
labelled label =
    Selector.containing [ Selector.exactText label ]


view : Workout -> Model -> Query.Single Msg
view workout model =
    Page.viewBriefing (Links.fromNames []) workout model
        |> Query.fromHtml
