module Today.PageTest exposing (suite)

import Date
import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Expect
import Fuzzers
import Html.Attributes
import NonEmpty exposing (NonEmpty)
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Timer.Format exposing (Format(..))
import Today.Page as Page
import Wiki.Links as Links
import Workouts.Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Favourites as Favourites
import Workouts.Filter exposing (Filter, init)
import Workouts.Prescription exposing (Prescription)
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Today.Page"
        [ Test.test "says so when no workout fits" <|
            \() ->
                view Nothing [] Page.init
                    |> Query.has [ Selector.text "No workout fits" ]
        , Test.test "shows a workout for the company you chose" <|
            \() ->
                Page.init
                    |> view (Just { init | company = WithPartner })
                        [ named "Alone" ( airSquats, [] )
                        , named "Together" ( { airSquats | company = WithPartner }, [] )
                        ]
                    |> Expect.all
                        [ Query.has [ Selector.text "Together" ]
                        , Query.hasNot [ Selector.text "Alone" ]
                        ]
        , Test.test "says which exercise belongs to which round" <|
            \() ->
                Page.init
                    |> view Nothing [ named "Alternating" ( metcon "Alternating" alternating, [] ) ]
                    |> Query.has [ Selector.text "Round 1", Selector.text "Round 2" ]
        , Test.test "names the kinds of blocks only when there are several" <|
            \() ->
                Expect.all
                    [ \() -> view Nothing [ named "One" ( airSquats, [] ) ] Page.init |> Query.hasNot [ Selector.text "Metcon" ]
                    , \() -> view Nothing [ named "Two" ( airSquats, [ airSquats ] ) ] Page.init |> Query.findAll [ Selector.tag "h3" ] |> Query.count (Expect.equal 2)
                    ]
                    ()
        , Test.test "another workout is the next that fits, and round again" <|
            \() ->
                List.range 0 3
                    |> List.map (\count -> List.repeat count () |> List.foldl (\_ -> pressAnother) Page.init |> shownOf [ "A", "B", "C" ])
                    |> Expect.equal [ Just "B", Just "C", Just "A", Just "B" ]
        , Test.test "offers no other workout when only one fits" <|
            \() ->
                view Nothing [ named "Only" ( airSquats, [] ) ] Page.init
                    |> Query.findAll another
                    |> Query.count (Expect.equal 0)
        , Test.fuzz Fuzzers.workout "every exercise leads to how it is done" <|
            \workout ->
                view (Just { init | equipment = List.map .id Equipment.all }) [ { workout | blocks = NonEmpty.map (\block -> { block | company = Solo }) workout.blocks } ] Page.init
                    |> Expect.all
                        (Workout.exercises workout
                            |> List.map (\{ id } -> Query.has [ Selector.attribute (Html.Attributes.href ("/exercises/" ++ id)) ])
                        )
        , Test.test "composes a workout from the blocks, then another, and goes back" <|
            \() ->
                let
                    composed : Page.Model
                    composed =
                        Page.init |> press (labelled "Compose a new workout")
                in
                Expect.all
                    [ \() -> view Nothing [] composed |> Query.has [ Selector.text "First" ]
                    , \() -> composed |> press [ ariaLabel "Compose another" ] |> view Nothing [] |> Query.has [ Selector.text "Second" ]
                    , \() -> composed |> press (labelled "Back to the workout of the day") |> Expect.equal Page.init
                    ]
                    ()
        , Test.test "composes only what fits the filter" <|
            \() ->
                view (Just { init | company = WithPartner }) [] Page.init
                    |> Query.hasNot [ Selector.text "Compose a new workout" ]
        ]


pressAnother : Page.Model -> Page.Model
pressAnother =
    pressIn [ named "A" ( airSquats, [] ), named "B" ( airSquats, [] ) ] another


press : List Selector -> Page.Model -> Page.Model
press =
    pressIn []


pressIn : List Workout -> List Selector -> Page.Model -> Page.Model
pressIn workouts which model =
    view Nothing workouts model
        |> Query.find (Selector.tag "button" :: which)
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> Page.update msg model)
        |> Result.withDefault model


labelled : String -> List Selector
labelled label =
    [ Selector.containing [ Selector.exactText label ] ]


ariaLabel : String -> Selector
ariaLabel label =
    Selector.attribute (Html.Attributes.attribute "aria-label" label)


shownOf : List String -> Page.Model -> Maybe String
shownOf names model =
    names
        |> List.filter (\name -> view Nothing (List.map (\each -> named each ( airSquats, [] )) names) model |> Query.has [ Selector.exactText name ] |> (==) Expect.pass)
        |> List.head


another : List Selector
another =
    [ ariaLabel "Another workout" ]


named : String -> NonEmpty Block -> Workout
named name blocks =
    { id = name, name = name, blocks = blocks }


metcon : String -> Prescription -> Block
metcon name prescription =
    { id = name, name = name, kind = Main Metcon, company = Solo, prescription = prescription, pairings = [] }


airSquats : Block
airSquats =
    metcon "Air squats" { format = Amrap { seconds = 60 }, rounds = ( ( Set.reps 10 Exercises.airSquat, [] ), [] ) }


alternating : Prescription
alternating =
    { format = Emom { rounds = 10, everySeconds = 60 }
    , rounds = ( ( Set.reps 10 Exercises.airSquat, [] ), [ ( Set.reps 10 Exercises.burpee, [] ) ] )
    }


view : Maybe Filter -> List Workout -> Page.Model -> Query.Single Page.Msg
view filter workouts model =
    Page.view (Links.fromNames []) (Date.fromRataDie 1) { filter = filter, favourites = Favourites.none } { workouts = workouts, blocks = [ { airSquats | id = "1", name = "First" }, { airSquats | id = "2", name = "Second" } ] } model
        |> Query.fromHtml
