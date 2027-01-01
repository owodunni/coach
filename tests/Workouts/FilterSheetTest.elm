module Workouts.FilterSheetTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz
import Html.Attributes
import Id
import Json.Encode as Encode
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import UI.Sheet as Sheet
import Wiki.Links as Links
import Workouts.Block exposing (Company(..))
import Workouts.Favourites as Favourites
import Workouts.Filter as Filter exposing (Setting(..), Time(..), init)
import Workouts.FilterSheet as FilterSheet exposing (Effect(..), Msg(..))
import Workouts.Style as Style


suite : Test
suite =
    Test.describe "Workouts.FilterSheet"
        [ Test.fuzz2 (Fuzz.oneOfValues Filter.allTimes) (Fuzz.oneOfValues Equipment.all) "what you choose ends up in the filter" <|
            \time item ->
                after [ TimeToggled time, EquipmentChosen [ item ] True, CompanyChosen WithPartner, StyleToggled Style.Flow, StyleToggled Style.Hiit, StyleToggled Style.Flow ]
                    |> .setting
                    |> Expect.equal (On { times = [ time ], equipment = [ item.id ], company = WithPartner, styles = [ Style.Hiit ], kindsLeftOut = [] })
        , Test.fuzz (Fuzz.shuffledList Filter.allTimes) "it does not matter in which order you choose the times" <|
            \times ->
                (after (List.map TimeToggled times)).setting |> Expect.equal (On { init | times = Filter.allTimes })
        , Test.test "choosing what is already so turns the filter on, and choosing a time again leaves any time" <|
            \() ->
                ( (after [ CompanyChosen Solo ]).setting, (after [ TimeToggled (UpTo 15), TimeToggled (UpTo 15) ]).setting )
                    |> Expect.equal ( On Filter.init, On Filter.init )
        , Test.fuzz (Fuzz.oneOfValues Equipment.all) "clearing the filter leaves only your equipment, which comes back with your next choice" <|
            \item ->
                let
                    chosen : List Msg
                    chosen =
                        [ TimeToggled (UpTo 15), CompanyChosen WithPartner, StyleToggled Style.Flow, EquipmentChosen [ item ] True, Cleared ]
                in
                Expect.all
                    [ \() -> (after chosen).setting |> Expect.equal (Off { equipment = [ item.id ] })
                    , \() -> (after (chosen ++ [ CompanyChosen Solo ])).setting |> Expect.equal (On { init | equipment = [ item.id ] })
                    ]
                    ()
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
                    , \() -> after [ FavouriteToggled item, Cleared ] |> stateOf item.id |> Expect.equal ( True, True )
                    ]
                    ()
        , Test.test "the box of a group checks all of it, and then none" <|
            \() ->
                [ pressBoxOfGroup (after []), pressBoxOfGroup (after []) |> Result.andThen pressBoxOfGroup ]
                    |> List.map (Result.map (.setting >> Filter.evenWhenOff >> .equipment))
                    |> Expect.equal
                        [ Ok (Equipment.all |> List.filter (.group >> (==) Equipment.barbell.group) |> List.map .id)
                        , Ok []
                        ]
        , Test.fuzz (Fuzz.shuffledList Filter.offeredKinds) "every kind of block is chosen until you take it off, in any order" <|
            \kinds ->
                [ [], kinds, kinds ++ kinds ]
                    |> List.map (List.map KindToggled >> after >> .setting >> Filter.evenWhenOff >> .kindsLeftOut)
                    |> Expect.equal [ [], Filter.offeredKinds, [] ]
        , Test.test "every choice is saved, but not what is unfolded" <|
            \() ->
                [ TimeToggled HourOrMore, EquipmentChosen [ Equipment.barbell ] True, FavouriteToggled Equipment.barbell, Cleared, GroupToggled Equipment.machines ]
                    |> List.map (\msg -> FilterSheet.update msg (FilterSheet.init Nothing) |> Tuple.second |> (/=) NoEffect)
                    |> Expect.equal [ True, True, True, True, False ]
        ]


{-| A sheet of 300 high, on a screen of 800.
-}
scrollTo : Int -> Result String Msg
scrollTo scrolled =
    view (FilterSheet.init Nothing)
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


view : FilterSheet.Model -> Query.Single Msg
view =
    FilterSheet.viewSheet Sheet.OverScreen (Links.fromNames []) { goesBy = Filter.whenOn, equipment = Equipment.all, found = 3, show = String.fromInt }
        >> Query.fromHtml


pressBoxOfGroup : FilterSheet.Model -> Result String FilterSheet.Model
pressBoxOfGroup model =
    view model
        |> Query.find [ Selector.attribute (Html.Attributes.attribute "aria-label" "All free weights") ]
        |> Event.simulate Event.click
        |> Event.toResult
        |> Result.map (\msg -> FilterSheet.update msg model |> Tuple.first)


after : List Msg -> FilterSheet.Model
after =
    List.foldl (\msg -> FilterSheet.update msg >> Tuple.first) (FilterSheet.init Nothing)


{-| Whether you have it, and whether it is a favourite.
-}
stateOf : Id.EquipmentId -> FilterSheet.Model -> ( Bool, Bool )
stateOf id { setting, favourites } =
    ( (Filter.evenWhenOff setting).equipment |> List.member id, Favourites.has id favourites )
