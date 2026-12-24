module Today.PageTest exposing (suite)

import Date
import Exercises.Equipment as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzzers
import Html.Attributes
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Timer.Format exposing (Format(..))
import Today.Page as Page
import Wiki.Links as Links
import Workouts.Block exposing (MainBlock, MainKind(..))
import Workouts.Filter exposing (Filter, init)
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Company(..), Workout)


suite : Test
suite =
    Test.describe "Today.Page"
        [ Test.test "says so when no workout fits" <|
            \() ->
                view Nothing [] Page.init
                    |> Query.has [ Selector.text "No workout fits" ]
        , Test.fuzz Fuzzers.workout "shows a workout for the company you chose" <|
            \workout ->
                let
                    withoutEquipment : Workout
                    withoutEquipment =
                        { workout | warmUp = Nothing, mainBlocks = ( airSquats, [] ) }
                in
                Page.init
                    |> view (Just { init | company = WithPartner })
                        [ { withoutEquipment | name = "Alone", company = Solo }
                        , { withoutEquipment | name = "Together", company = WithPartner }
                        ]
                    |> Expect.all
                        [ Query.has [ Selector.text "Together" ]
                        , Query.hasNot [ Selector.text "Alone" ]
                        ]
        , Test.fuzz Fuzzers.workout "says which exercise belongs to which round" <|
            \workout ->
                Page.init
                    |> view Nothing [ { workout | company = Solo, warmUp = Nothing, mainBlocks = ( alternating, [] ) } ]
                    |> Query.has [ Selector.text "Round 1", Selector.text "Round 2" ]
        , Test.test "names the kinds of blocks only when there are several" <|
            \() ->
                Expect.all
                    [ \() -> view Nothing [ named "One" [] ] Page.init |> Query.hasNot [ Selector.text "Metcon" ]
                    , \() -> view Nothing [ named "Two" [ airSquats ] ] Page.init |> Query.findAll [ Selector.tag "h3" ] |> Query.count (Expect.equal 2)
                    ]
                    ()
        , Test.test "another workout is the next that fits, and round again" <|
            \() ->
                List.range 0 3
                    |> List.map (\count -> List.repeat count () |> List.foldl (\_ -> pressAnother) Page.init |> shownOf [ "A", "B", "C" ])
                    |> Expect.equal [ Just "B", Just "C", Just "A", Just "B" ]
        , Test.test "offers no other workout when only one fits" <|
            \() ->
                view Nothing [ named "Only" [] ] Page.init
                    |> Query.findAll another
                    |> Query.count (Expect.equal 0)
        , Test.fuzz Fuzzers.workout "every exercise leads to how it is done" <|
            \workout ->
                view (Just { init | equipment = Equipment.all }) [ { workout | company = Solo } ] Page.init
                    |> Expect.all
                        (Workout.exercises workout
                            |> List.map (\{ id } -> Query.has [ Selector.attribute (Html.Attributes.href ("/exercises/" ++ id)) ])
                        )
        ]


pressAnother : Page.Model -> Page.Model
pressAnother model =
    view Nothing [ named "A" [], named "B" [] ] model
        |> Query.find another
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Page.update msg model)
        |> Result.withDefault model


shownOf : List String -> Page.Model -> Maybe String
shownOf names model =
    names
        |> List.filter (\name -> view Nothing (List.map (\each -> named each []) names) model |> Query.has [ Selector.exactText name ] |> (==) Expect.pass)
        |> List.head


another : List Selector
another =
    [ Selector.attribute (Html.Attributes.attribute "aria-label" "Another workout") ]


named : String -> List MainBlock -> Workout
named name others =
    { id = name, name = name, company = Solo, warmUp = Nothing, mainBlocks = ( airSquats, others ) }


alternating : MainBlock
alternating =
    { skillBlocks = []
    , kind = Metcon
    , prescription =
        { format = Emom { rounds = 10, everySeconds = 60 }
        , rounds = ( ( Set.reps 10 Exercises.airSquat, [] ), [ ( Set.reps 10 Exercises.burpee, [] ) ] )
        }
    }


airSquats : MainBlock
airSquats =
    { skillBlocks = []
    , kind = Metcon
    , prescription = { format = Amrap { seconds = 60 }, rounds = ( ( Set.reps 10 Exercises.airSquat, [] ), [] ) }
    }


view : Maybe Filter -> List Workout -> Page.Model -> Query.Single Page.Msg
view filter workouts model =
    Page.view (Links.fromNames []) (Date.fromRataDie 1) filter workouts model
        |> Query.fromHtml
