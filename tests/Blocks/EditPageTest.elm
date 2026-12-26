module Blocks.EditPageTest exposing (suite)

import Blocks.EditPage as Page exposing (Effect(..), Msg(..))
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Html.Attributes as Attr
import Json.Encode as Encode
import NonEmpty
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Timer.Format as Format
import Wiki.Links as Links
import Workouts.Block exposing (Block)
import Workouts.Prescription as Prescription
import Workouts.Set as Set exposing (Load(..), Target(..))


suite : Test
suite =
    Test.describe "Blocks.EditPage"
        [ Test.fuzz2 (Fuzzers.block (Fuzz.oneOfValues Exercises.all)) (Fuzz.listOfLengthBetween 1 6 button) "the clock reaches every round that you add" <|
            \block buttons ->
                List.foldl press (Page.init { block | prescription = squats.prescription }) buttons
                    |> .block
                    |> roundsBeyondFormat
                    |> Expect.equal 0
        , Test.test "adds a round to a format that had only one" <|
            \() ->
                Page.init squats
                    |> press "For time"
                    |> press "Add a different round"
                    |> .block
                    |> Expect.all
                        [ .prescription >> .rounds >> NonEmpty.length >> Expect.equal 2
                        , roundsBeyondFormat >> Expect.equal 0
                        ]
        , Test.test "offers half kilos where dumbbells and plates come in them" <|
            \() ->
                Page.init { squats | prescription = Prescription.mapSets (Set.lifting (Kilograms { men = 20, women = 15 })) squats.prescription }
                    |> view
                    |> Expect.all
                        [ Query.has [ Selector.tag "option", Selector.containing [ Selector.exactText "22.5" ] ]
                        , Query.hasNot [ Selector.tag "option", Selector.containing [ Selector.exactText "23.5" ] ]
                        ]
        , Test.test "adds an option to a set, and takes it away" <|
            \() ->
                let
                    names : Page.Model -> List String
                    names =
                        .block >> .prescription >> Prescription.allSets >> List.map (.options >> Set.optionsName)

                    withOption : Page.Model
                    withOption =
                        Page.init squats |> select "Option 2" "Burpees"
                in
                Expect.all
                    [ \() -> names withOption |> Expect.equal [ "Air squats or Burpees" ]
                    , \() -> withOption |> select "Option 2" "No other option" |> names |> Expect.equal [ "Air squats" ]
                    , \() -> view withOption |> Query.has [ Selector.exactText "Option 3" ]
                    ]
                    ()
        , Test.test "women follow the distance for men until they have their own" <|
            \() ->
                let
                    runs : Page.Model
                    runs =
                        Page.init { squats | prescription = Prescription.mapSets (\set -> { set | target = Meters (Set.forEveryone 400) }) squats.prescription }

                    distances : Page.Model -> List Target
                    distances =
                        .block >> .prescription >> Prescription.allSets >> List.map .target
                in
                Expect.all
                    [ \() -> runs |> select "Men" "500" |> distances |> Expect.equal [ Meters (Set.forEveryone 500) ]
                    , \() -> runs |> select "Women" "300" |> select "Men" "500" |> distances |> Expect.equal [ Meters { men = 500, women = 300 } ]
                    ]
                    ()
        , Test.test "cannot be saved without a name" <|
            \() ->
                Page.init squats
                    |> view
                    |> Query.find [ Selector.tag "button", Selector.containing [ Selector.exactText "Save" ] ]
                    |> Query.has [ Selector.disabled True ]
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.all)) "saves what you see" <|
            \block ->
                Page.init { block | name = " Mine " }
                    |> Page.update SavePressed
                    |> Tuple.second
                    |> Expect.equal (Save { block | name = "Mine" })
        , Test.test "asks before it deletes" <|
            \() ->
                Page.init { squats | name = "Mine" }
                    |> Page.update DeletePressed
                    |> Tuple.first
                    |> view
                    |> Query.has [ Selector.text "Delete Mine for good?" ]
        , Test.test "cannot be saved as a kind that breaks a workout" <|
            \() ->
                Page.view (Links.fromNames []) { title = "Edit", usedBy = [], breaks = always [ "My workout" ] } { exercises = [], blocks = [] } (Page.init { squats | name = "Mine" })
                    |> Query.fromHtml
                    |> Query.has [ Selector.text "no longer fits where it is in My workout" ]
        , Test.test "offers no more rounds than the clock can run" <|
            \() ->
                let
                    withRounds : Int -> Page.Model
                    withRounds count =
                        let
                            { prescription } =
                                squats
                        in
                        Page.init { squats | prescription = { prescription | rounds = ( Tuple.first prescription.rounds, List.repeat (count - 1) (Tuple.first prescription.rounds) ) } }
                in
                Expect.all
                    [ \() -> view (withRounds 99) |> Query.has [ Selector.exactText "Add a different round" ]
                    , \() -> view (withRounds 100) |> Query.hasNot [ Selector.exactText "Add a different round" ]
                    ]
                    ()
        , Test.test "cannot be deleted while a workout uses it" <|
            \() ->
                Page.view (Links.fromNames []) { title = "Edit", usedBy = [ "My workout" ], breaks = always [] } { exercises = [], blocks = [] } (Page.init squats |> Page.update DeletePressed |> Tuple.first)
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.text "used by My workout" ]
                        , Query.hasNot [ Selector.text "Yes, delete it" ]
                        ]
        ]


squats : Block
squats =
    Page.blank Exercises.airSquat


button : Fuzzer String
button =
    Fuzz.oneOfValues [ "Add a different round", "Add a rest round", "Add a set", "For time", "EMOM", "Intervals", "AMRAP", "Remove round 2", "Less" ]


{-| The first button with that name, if there is one.
-}
press : String -> Page.Model -> Page.Model
press name model =
    [ Selector.containing [ Selector.exactText name ], Selector.attribute (Attr.attribute "aria-label" name) ]
        |> List.filterMap
            (\isNamed ->
                view model
                    |> Query.findAll [ Selector.tag "button", isNamed ]
                    |> Query.first
                    |> Event.simulate Event.click
                    |> Event.toResult
                    |> Result.toMaybe
            )
        |> List.head
        |> Maybe.map (\msg -> Page.update msg model |> Tuple.first)
        |> Maybe.withDefault model


select : String -> String -> Page.Model -> Page.Model
select label option model =
    let
        field : Query.Single Msg
        field =
            view model |> Query.find [ Selector.tag "label", Selector.containing [ Selector.exactText label ] ]
    in
    List.range 0 100
        |> List.filter (\index -> field |> Query.findAll [ Selector.tag "option" ] |> Query.index index |> Query.has [ Selector.exactText option ] |> (==) Expect.pass)
        |> List.head
        |> Maybe.andThen (\index -> field |> Query.find [ Selector.tag "select" ] |> Event.simulate (Event.custom "change" (chosen (String.fromInt index))) |> Event.toResult |> Result.toMaybe)
        |> Maybe.map (\msg -> Page.update msg model |> Tuple.first)
        |> Maybe.withDefault model


chosen : String -> Encode.Value
chosen value =
    Encode.object [ ( "target", Encode.object [ ( "value", Encode.string value ) ] ) ]


view : Page.Model -> Query.Single Msg
view model =
    Page.view (Links.fromNames []) { title = "Edit", usedBy = [], breaks = always [] } { exercises = Exercises.all, blocks = [] } model
        |> Query.fromHtml


roundsBeyondFormat : Block -> Int
roundsBeyondFormat { prescription } =
    Format.fixedRoundCount prescription.format
        |> Maybe.map (\count -> max 0 (NonEmpty.length prescription.rounds - count))
        |> Maybe.withDefault 0
