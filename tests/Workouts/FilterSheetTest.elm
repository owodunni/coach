module Workouts.FilterSheetTest exposing (suite)

import Exercises.Equipment exposing (Group(..))
import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Html.Attributes
import Json.Encode as Encode
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Wiki.Links as Links
import Workouts.Block exposing (Company(..))
import Workouts.Favourites as Favourites
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.FilterSheet as FilterSheet exposing (Effect(..), Msg(..))


suite : Test
suite =
    Test.describe "Workouts.FilterSheet"
        [ Test.fuzz2 (Fuzz.oneOfValues [ Minutes 10, Minutes 30, AnyTime ]) (Fuzz.oneOfValues Equipment.all) "what you choose ends up in the filter" <|
            \time item ->
                after [ TimeChosen time, EquipmentChecked [ item ] True, CompanyChosen WithPartner ]
                    |> .filter
                    |> Expect.equal (Just { time = time, equipment = [ item.id ], company = WithPartner })
        , Test.test "choosing what is already so sets the filter, and clearing it does not" <|
            \() ->
                ( (after [ CompanyChosen Solo ]).filter, (after [ CompanyChosen Solo, Cleared ]).filter )
                    |> Expect.equal ( Just Filter.init, Nothing )
        , Test.fuzz (Fuzz.oneOfValues [ ( "Just me", Solo ), ( "With a partner", WithPartner ) ]) "the company you tap is the one chosen" <|
            \( label, company ) ->
                view Nothing 3 []
                    |> Query.find [ Selector.tag "button", Selector.containing [ Selector.exactText label ] ]
                    |> Event.simulate Event.click
                    |> Event.expect (CompanyChosen company)
        , Test.test "without a filter, shows as chosen what the screen goes by" <|
            \() ->
                Expect.all
                    [ \() -> view Nothing 3 [] |> Query.findAll chosen |> Query.count (Expect.equal 0)
                    , \() -> view (Just Filter.init) 3 [] |> Query.findAll chosen |> Query.count (Expect.equal 2)
                    , \() ->
                        view (Just Filter.init) 3 [ TimeChosen (Minutes 10), GroupToggled Machines, EquipmentChecked [ Equipment.jumpRope ] True ]
                            |> Expect.all
                                [ Query.findAll chosen >> Query.count (Expect.equal 2)
                                , Query.find [ checkbox "true" ] >> Query.has [ Selector.text "Jump rope" ]
                                , Query.has [ checkbox "mixed" ]
                                ]
                    ]
                    ()
        , Test.fuzz (Fuzz.oneOfValues [ ( 6, "Show 6 workouts" ), ( 1, "Show 1 workout" ), ( 0, "No workout fits" ) ]) "says how many workouts you will see" <|
            \( found, label ) ->
                view Nothing found []
                    |> Query.has [ Selector.exactText label ]
        , Test.fuzz (Fuzz.intRange -300 -270) "closes when it is swiped nearly out of sight" <|
            \scrolled ->
                scrollTo scrolled |> Expect.equal (Ok Closed)
        , Test.fuzz (Fuzz.intRange -269 0) "stays open while more of it can be seen" <|
            \scrolled ->
                scrollTo scrolled |> Expect.err
        , Test.fuzz (Fuzz.oneOfValues Equipment.all) "a favourite is equipment that you have, until you say that you do not" <|
            \item ->
                Expect.all
                    [ \() -> after [ FavouriteToggled item ] |> stateOf item.id |> Expect.equal ( True, True )
                    , \() -> after [ FavouriteToggled item, EquipmentChecked [ item ] False ] |> stateOf item.id |> Expect.equal ( False, True )
                    , \() -> after [ FavouriteToggled item, FavouriteToggled item ] |> stateOf item.id |> Expect.equal ( True, False )
                    , \() -> after [ FavouriteToggled item, Cleared ] |> stateOf item.id |> Expect.equal ( False, True )
                    ]
                    ()
        , Test.test "the box of a group checks all of it, and then none" <|
            \() ->
                let
                    pressAll : FilterSheet.Model -> Result String FilterSheet.Model
                    pressAll model =
                        viewModel Nothing 3 model
                            |> Query.find [ Selector.attribute (Html.Attributes.attribute "aria-label" "All free weights") ]
                            |> Event.simulate Event.click
                            |> Event.toResult
                            |> Result.map (\msg -> FilterSheet.update msg model |> Tuple.first)

                    equipmentOf : FilterSheet.Model -> Maybe (List String)
                    equipmentOf =
                        .filter >> Maybe.map .equipment
                in
                Expect.all
                    [ \() -> pressAll (after []) |> Result.map equipmentOf |> Expect.equal (Ok (Just (Equipment.all |> List.filter (.group >> (==) FreeWeights) |> List.map .id)))
                    , \() -> pressAll (after []) |> Result.andThen pressAll |> Result.map equipmentOf |> Expect.equal (Ok (Just []))
                    ]
                    ()
        , Test.test "every choice is saved, but not what is unfolded" <|
            \() ->
                [ TimeChosen AnyTime, EquipmentChecked [ Equipment.barbell ] True, FavouriteToggled Equipment.barbell, Cleared, GroupToggled Machines ]
                    |> List.map (\msg -> FilterSheet.update msg (FilterSheet.init Nothing) |> Tuple.second |> isSave)
                    |> Expect.equal [ True, True, True, True, False ]
        , Test.test "counts your choices on the button" <|
            \() ->
                after [ TimeChosen (Minutes 10), CompanyChosen WithPartner ]
                    |> FilterSheet.viewButton Equipment.all
                    |> Query.fromHtml
                    |> Query.has [ Selector.exactText "2" ]
        ]


{-| A sheet of 300 high, on a screen of 800.
-}
scrollTo : Int -> Result String Msg
scrollTo scrolled =
    view Nothing 3 []
        |> Event.simulate
            (Event.custom "scroll"
                (Encode.object
                    [ ( "target"
                      , Encode.object
                            [ ( "scrollTop", Encode.int scrolled )
                            , ( "scrollHeight", Encode.int 1100 )
                            , ( "clientHeight", Encode.int 800 )
                            ]
                      )
                    ]
                )
            )
        |> Event.toResult


chosen : List Selector
chosen =
    [ Selector.attribute (Html.Attributes.attribute "aria-pressed" "true") ]


after : List Msg -> FilterSheet.Model
after =
    List.foldl (\msg -> FilterSheet.update msg >> Tuple.first) (FilterSheet.init Nothing)


checkbox : String -> Selector
checkbox state =
    Selector.all
        [ Selector.attribute (Html.Attributes.attribute "role" "checkbox")
        , Selector.attribute (Html.Attributes.attribute "aria-checked" state)
        ]


{-| Whether you have it, and whether it is a favourite.
-}
stateOf : String -> FilterSheet.Model -> ( Bool, Bool )
stateOf id { filter, favourites } =
    ( filter |> Maybe.map (.equipment >> List.member id) |> Maybe.withDefault False, Favourites.has id favourites )


isSave : FilterSheet.Effect -> Bool
isSave effect =
    case effect of
        Save _ ->
            True

        _ ->
            False


view : Maybe Filter -> Int -> List Msg -> Query.Single Msg
view whenNotSet found =
    after >> viewModel whenNotSet found


viewModel : Maybe Filter -> Int -> FilterSheet.Model -> Query.Single Msg
viewModel whenNotSet found model =
    FilterSheet.viewSheet (Links.fromNames []) { whenNotSet = whenNotSet, equipment = Equipment.all, found = found } model
        |> Query.fromHtml
