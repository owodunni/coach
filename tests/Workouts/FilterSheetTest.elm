module Workouts.FilterSheetTest exposing (suite)

import Exercises.Equipment as Equipment exposing (Equipment(..))
import Expect
import Fuzz
import Html.Attributes
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Wiki.Links as Links
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.FilterSheet as FilterSheet exposing (Msg(..))
import Workouts.Workout exposing (Company(..))


suite : Test
suite =
    Test.describe "Workouts.FilterSheet"
        [ Test.fuzz2 (Fuzz.oneOfValues [ Minutes 10, Minutes 30, AnyTime ]) (Fuzz.oneOfValues Equipment.all) "what you choose ends up in the filter" <|
            \time item ->
                after [ TimeChosen time, EquipmentToggled item, CompanyChosen WithPartner ]
                    |> .filter
                    |> Expect.equal (Just { time = time, equipment = [ item ], company = WithPartner })
        , Test.test "choosing what is already so sets the filter, and clearing it does not" <|
            \() ->
                ( (after [ CompanyChosen Solo ]).filter, (after [ CompanyChosen Solo, Cleared ]).filter )
                    |> Expect.equal ( Just Filter.init, Nothing )
        , Test.fuzz (Fuzz.oneOfValues [ ( "Just me", Solo ), ( "With a partner", WithPartner ) ]) "the company you tap is the one chosen" <|
            \( label, company ) ->
                view Nothing 3 [ Opened ]
                    |> Query.find [ Selector.tag "button", Selector.containing [ Selector.exactText label ] ]
                    |> Event.simulate Event.click
                    |> Event.expect (CompanyChosen company)
        , Test.test "without a filter, shows as chosen what the screen goes by" <|
            \() ->
                Expect.all
                    [ \() -> view Nothing 3 [ Opened ] |> Query.findAll chosen |> Query.count (Expect.equal 0)
                    , \() -> view (Just Filter.init) 3 [ Opened ] |> Query.findAll chosen |> Query.count (Expect.equal 2)
                    , \() -> view (Just Filter.init) 3 [ Opened, TimeChosen (Minutes 10), EquipmentToggled JumpRope ] |> Query.findAll chosen |> Query.count (Expect.equal 3)
                    ]
                    ()
        , Test.fuzz (Fuzz.oneOfValues [ ( 6, "Show 6 workouts" ), ( 1, "Show 1 workout" ), ( 0, "No workout fits" ) ]) "says how many workouts you will see" <|
            \( found, label ) ->
                view Nothing found [ Opened ]
                    |> Query.has [ Selector.exactText label ]
        , Test.test "counts your choices on the button" <|
            \() ->
                view Nothing 3 [ TimeChosen (Minutes 10), CompanyChosen WithPartner ]
                    |> Query.has [ Selector.exactText "2" ]
        ]


chosen : List Selector
chosen =
    [ Selector.attribute (Html.Attributes.attribute "aria-pressed" "true") ]


after : List Msg -> FilterSheet.Model
after =
    List.foldl FilterSheet.update FilterSheet.init


view : Maybe Filter -> Int -> List Msg -> Query.Single Msg
view whenNotSet found msgs =
    FilterSheet.view (Links.fromNames []) { whenNotSet = whenNotSet, found = found, hasActions = False } (after msgs)
        |> Query.fromHtml
