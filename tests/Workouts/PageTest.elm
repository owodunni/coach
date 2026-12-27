module Workouts.PageTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Fuzzers
import Html.Attributes as Attr
import NonEmpty
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Timer.Format exposing (Format(..))
import UI.Sheet as Sheet
import Wiki.Links as Links
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Kind(..), MainKind(..))
import Workouts.Library
import Workouts.Page as Page exposing (Effect(..), Model, Msg)
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Page"
        [ Test.fuzz Fuzzers.workout "a workout starts as prescribed, block by block" <|
            \workout ->
                Page.init
                    |> press "Start workout" workout
                    |> Tuple.second
                    |> Expect.equal (StartClock workout (workout.blocks |> NonEmpty.map (Attempt.start (always Nothing) [])))
        , Test.test "a remix is done with its changes, and its original as prescribed" <|
            \() ->
                let
                    remix : Workout
                    remix =
                        { cindy | id = "own-1", remix = Just { original = Workout.original cindy, changes = pushUpsOnYourKnees } }
                in
                Expect.all
                    [ \_ -> Page.init |> view remix |> Query.has [ Selector.text " with your changes" ]
                    , \_ -> Page.init |> view cindy |> Query.has [ Selector.text " as prescribed" ]
                    , \_ -> Page.init |> pressIn (view remix Page.init) (Selector.attribute (Attr.attribute "aria-label" "Do Push-ups as prescribed")) |> Tuple.second |> Expect.equal (SaveChanges remix [])
                    ]
                    ()
        , Test.test "a change in the sheet is to be saved" <|
            \() ->
                Page.init
                    |> pressInSheet cindy (labelled "On your knees")
                    |> Expect.equal ( Page.init, SaveChanges cindy pushUpsOnYourKnees )
        , Test.test "a remix keeps the options that you picked in its original" <|
            \() ->
                Page.init
                    |> pressInSheet runOrRope (labelled "Double-unders")
                    |> Tuple.first
                    |> Page.movePicks { from = runOrRope.id, to = "own-1", renumber = Just }
                    |> view { runOrRope | id = "own-1" }
                    |> Query.hasNot [ Selector.exactText "Run" ]
        , Test.test "the options that you picked move along with their block" <|
            \() ->
                Page.init
                    |> pressInSheet runOrRope (labelled "Double-unders")
                    |> Tuple.first
                    |> Page.movePicks { from = runOrRope.id, to = "own-1", renumber = \number -> Just (number + 1) }
                    |> view { runOrRope | id = "own-1", blocks = ( NonEmpty.last heavyFives.blocks, NonEmpty.toList runOrRope.blocks ) }
                    |> Query.hasNot [ Selector.exactText "Run" ]
        , Test.test "an option that you pick is what you do, and still Rx" <|
            \() ->
                Page.init
                    |> pressInSheet runOrRope (labelled "Double-unders")
                    |> Tuple.first
                    |> view runOrRope
                    |> Expect.all
                        [ Query.has [ Selector.text " as prescribed" ]
                        , Query.has [ Selector.text "Double-unders" ]
                        , Query.hasNot [ Selector.exactText "Run" ]
                        ]
        , Test.test "Change asks for the sheet, and Done and tapping beside it to close it" <|
            \() ->
                Expect.all
                    [ \_ -> Page.init |> press "Change" cindy |> Expect.equal ( Page.init, OpenSheet cindy )
                    , \_ -> Page.init |> pressInSheet cindy (labelled "Done") |> Expect.equal ( Page.init, CloseSheet )
                    , \_ -> Page.init |> pressInSheet cindy (Selector.attribute (Attr.attribute "aria-label" "Close")) |> Expect.equal ( Page.init, CloseSheet )
                    ]
                    ()
        ]


runOrRope : Workout
runOrRope =
    { id = "run-or-rope"
    , name = "Run or rope"
    , blocks =
        ( Block.unnamed (Main Metcon)
            { format = Amrap { seconds = 600 }
            , rounds = ( [ Set.reps 50 Exercises.run |> Set.withOption Exercises.doubleUnder ], [] )
            }
        , []
        )
    , video = Nothing
    , sources = []
    , remix = Nothing
    }


cindy : Workout
cindy =
    Workouts.Library.all |> List.filter (.id >> (==) "cindy") |> List.head |> Maybe.withDefault heavyFives


heavyFives : Workout
heavyFives =
    Workouts.Library.heavyFives


pushUpsOnYourKnees : Workout.Changes
pushUpsOnYourKnees =
    [ ( 0, ( Exercises.pushUp, Scale "on your knees" ) ) ]


press : String -> Workout -> Model -> ( Model, Effect )
press label workout model =
    pressIn (view workout model) (labelled label) model


pressInSheet : Workout -> Selector -> Model -> ( Model, Effect )
pressInSheet workout which model =
    pressIn (Page.viewSheet Sheet.OverScreen (Links.fromNames []) Exercises.all workout model |> Query.fromHtml) which model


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
    Page.view (Links.fromNames []) Exercises.all workout model
        |> Query.fromHtml
