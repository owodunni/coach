module Workouts.PageTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Fuzzers
import Id
import NonEmpty
import Preferences.Preference as Preference exposing (Preference(..))
import Pressing
import Samples exposing (cindy, heavyFives)
import Test exposing (Test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import UI.Sheet as Sheet
import Wiki.Links as Links
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Kind(..), MainKind(..))
import Workouts.EarlierResults as EarlierResults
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
                        { cindy | id = Id.fromString "own-1", remix = Just { original = Workout.original cindy, changes = pushUpsOnYourKnees } }
                in
                Expect.all
                    [ \_ -> Page.init |> view remix |> Query.has [ Selector.text " with changes" ]
                    , \_ -> Page.init |> view cindy |> Query.has [ Selector.text " as prescribed" ]
                    , \_ -> Page.init |> pressIn (view remix Page.init) (Pressing.called "Do Push-ups as prescribed") |> Tuple.second |> Expect.equal (SaveChanges remix [])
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
                    |> Page.movePicks { from = runOrRope.id, to = Id.fromString "own-1", renumber = \number -> Just (number + 1) }
                    |> view { runOrRope | id = Id.fromString "own-1", blocks = ( NonEmpty.last heavyFives.blocks, NonEmpty.toList runOrRope.blocks ) }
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
        , Test.test "every option in the briefing has a star of its own" <|
            \() ->
                [ Exercises.run, Exercises.doubleUnder ]
                    |> List.map (\{ name } -> Page.init |> pressIn (view runOrRope Page.init) (Pressing.called ("Favourite: " ++ name)) |> Tuple.second)
                    |> Expect.equal (List.map (\{ id, name } -> TogglePreference { subject = Preference.forExercise id, name = name } Favourite) [ Exercises.run, Exercises.doubleUnder ])
        , Test.test "the briefing lists the exercises of a follow-along" <|
            \() ->
                Page.init
                    |> view (Samples.workout "Flow" ( Block.unnamed (Main Flow) (Samples.followAlong [ Exercises.kettlebellSwing ]), [] ))
                    |> Query.has [ Selector.exactText "Kettlebell swings" ]
        , Test.test "only the main blocks are unfolded, until you tap another" <|
            \() ->
                let
                    warmedUp : Workout
                    warmedUp =
                        Samples.workout "Warm" ( Samples.block "Easy" WarmUp (Samples.amrap 60 [ Set.reps 5 Exercises.airSquat ]), [ Samples.block "Hard" (Main Metcon) (Samples.amrap 600 [ Set.reps 5 Exercises.pushUp ]) ] )

                    unfolded : Model
                    unfolded =
                        Page.init |> pressIn (view warmedUp Page.init) (Pressing.called "What to do in Easy") |> Tuple.first
                in
                Expect.all
                    [ \_ -> Page.init |> view warmedUp |> Query.has [ Selector.text "Easy", Selector.text "Push-ups" ]
                    , \_ -> Page.init |> view warmedUp |> Query.hasNot [ Selector.text "Air squats" ]
                    , \_ -> unfolded |> view warmedUp |> Query.has [ Selector.text "Air squats" ]
                    ]
                    ()
        , Test.test "Change asks for the sheet, and Done and tapping beside it to close it" <|
            \() ->
                Expect.all
                    [ \_ -> Page.init |> press "Change" cindy |> Expect.equal ( Page.init, OpenSheet cindy )
                    , \_ -> Page.init |> pressInSheet cindy (labelled "Done") |> Expect.equal ( Page.init, CloseSheet )
                    , \_ -> Page.init |> pressInSheet cindy (Pressing.called "Close") |> Expect.equal ( Page.init, CloseSheet )
                    ]
                    ()
        ]


runOrRope : Workout
runOrRope =
    Samples.workout "Run or rope" ( Block.unnamed (Main Metcon) (Samples.amrap 600 [ Set.reps 50 Exercises.run |> Set.withOption Exercises.doubleUnder ]), [] )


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
    Pressing.press [ which ] shown
        |> Result.map (\msg -> Page.update msg model)
        |> Result.withDefault ( model, NoEffect )


labelled : String -> Selector
labelled label =
    Selector.containing [ Selector.exactText label ]


view : Workout -> Model -> Query.Single Msg
view workout model =
    Page.view (Links.fromNames []) { exercises = Exercises.all, preferences = Preference.none, today = Nothing, earlier = EarlierResults.none, possible = { equipment = [], avoided = [] } } { withAnotherWarmUp = Nothing, missesWarmUp = False } workout model
        |> Query.fromHtml
