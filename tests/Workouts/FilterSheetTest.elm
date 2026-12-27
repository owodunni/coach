module Workouts.FilterSheetTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Html.Attributes
import Json.Encode as Encode
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import UI.Sheet as Sheet
import Wiki.Links as Links
import Workouts.Block exposing (Company(..))
import Workouts.Favourites as Favourites
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.FilterSheet as FilterSheet exposing (Effect(..), Msg(..))
import Workouts.Style as Style


suite : Test
suite =
    Test.describe "Workouts.FilterSheet"
        [ Test.fuzz2 (Fuzz.oneOfValues [ Minutes 10, Minutes 30, MinutesOrMore 45 ]) (Fuzz.oneOfValues Equipment.all) "what you choose ends up in the filter" <|
            \time item ->
                after [ TimeToggled time, EquipmentChosen [ item ] True, CompanyChosen WithPartner, StyleToggled Style.Flow, StyleToggled Style.Hiit, StyleToggled Style.Flow ]
                    |> .filter
                    |> Expect.equal (Just { time = Just time, equipment = [ item.id ], company = WithPartner, styles = [ Style.Hiit ] })
        , Test.test "choosing what is already so sets the filter, and clearing it does not" <|
            \() ->
                ( (after [ CompanyChosen Solo ]).filter, (after [ CompanyChosen Solo, Cleared ]).filter )
                    |> Expect.equal ( Just Filter.init, Nothing )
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
                    , \() -> after [ FavouriteToggled item, EquipmentChosen [ item ] False ] |> stateOf item.id |> Expect.equal ( False, True )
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
                    [ \() -> pressAll (after []) |> Result.map equipmentOf |> Expect.equal (Ok (Just (Equipment.all |> List.filter (.group >> (==) Equipment.freeWeights) |> List.map .id)))
                    , \() -> pressAll (after []) |> Result.andThen pressAll |> Result.map equipmentOf |> Expect.equal (Ok (Just []))
                    ]
                    ()
        , Test.test "every choice is saved, but not what is unfolded" <|
            \() ->
                [ TimeToggled (MinutesOrMore 45), EquipmentChosen [ Equipment.barbell ] True, FavouriteToggled Equipment.barbell, Cleared, GroupToggled Equipment.machines ]
                    |> List.map (\msg -> FilterSheet.update msg (FilterSheet.init Nothing) |> Tuple.second |> (/=) NoEffect)
                    |> Expect.equal [ True, True, True, True, False ]
        ]


{-| A sheet of 300 high, on a screen of 800.
-}
scrollTo : Int -> Result String Msg
scrollTo scrolled =
    view Nothing 3 []
        |> Query.children []
        |> Query.first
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


after : List Msg -> FilterSheet.Model
after =
    List.foldl (\msg -> FilterSheet.update msg >> Tuple.first) (FilterSheet.init Nothing)


{-| Whether you have it, and whether it is a favourite.
-}
stateOf : String -> FilterSheet.Model -> ( Bool, Bool )
stateOf id { filter, favourites } =
    ( filter |> Maybe.map (.equipment >> List.member id) |> Maybe.withDefault False, Favourites.has id favourites )


view : Maybe Filter -> Int -> List Msg -> Query.Single Msg
view whenNotSet found =
    after >> viewModel whenNotSet found


viewModel : Maybe Filter -> Int -> FilterSheet.Model -> Query.Single Msg
viewModel whenNotSet found model =
    FilterSheet.viewSheet Sheet.OverScreen (Links.fromNames []) { whenNotSet = whenNotSet, equipment = Equipment.all, found = found, show = \count -> "Show " ++ String.fromInt count } model
        |> Query.fromHtml
