module AddressTest exposing (suite)

import Address exposing (Address, Move(..), Sheet(..))
import Expect
import Fuzz exposing (Fuzzer)
import Id
import NonEmpty exposing (NonEmpty)
import Preferences.Explanation as Explanation exposing (Explanation)
import Route exposing (Route(..))
import Test exposing (Test)
import Url


suite : Test
suite =
    Test.describe "Address"
        [ Test.fuzz history "leads back to what is open" <|
            \( current, _ ) ->
                Url.fromString ("http://localhost" ++ Address.toHref current)
                    |> Maybe.map Address.fromUrl
                    |> Expect.equal (Just current)
        , Test.fuzz history "its steps lead back to the screen, with nothing open" <|
            \(( current, _ ) as visited) ->
                goBack (Address.stepsToScreen current) visited
                    |> Tuple.first
                    |> Expect.equal (Address.only current.screen)
        , Test.fuzz2 Fuzz.bool history "a link always brings its page to the front" <|
            \isWide visited ->
                visit (Address.follow { isWide = isWide } (Exercise (Id.fromString "burpee"))) visited
                    |> Tuple.first
                    |> Address.front
                    |> Expect.equal (Exercise (Id.fromString "burpee"))
        , Test.test "a sheet beside the screen gives way to the page of a link in it" <|
            \() ->
                ( Address.only Today, [] )
                    |> visit (Address.follow { isWide = True } (Exercise (Id.fromString "burpee")))
                    |> visit (Address.openSheet FilterSheet Today)
                    |> visit (Address.follow { isWide = True } (Article (Id.fromString "filter")))
                    |> NonEmpty.toList
                    |> List.map Address.toHref
                    |> Expect.equal [ "/#2+/wiki/filter", "/#1+/exercises/burpee", "/" ]
        , Test.fuzz2 Fuzz.bool history "a link to the screen itself closes what is open" <|
            \isWide (( current, _ ) as visited) ->
                visit (Address.follow { isWide = isWide } current.screen) visited
                    |> Tuple.first
                    |> Expect.equal (Address.only current.screen)
        , Test.fuzz3 Fuzz.bool history explanation "an explanation closes to what was under it, also after a link in it" <|
            \isWide (( current, _ ) as visited) explained ->
                let
                    explaining : NonEmpty Address
                    explaining =
                        visit (Address.explain explained) ( { current | explanation = Nothing }, NonEmpty.toList visited )
                in
                [ visit Address.close explaining
                , explaining |> visit (Address.follow { isWide = isWide } (Article (Id.fromString "favourite"))) |> goBack 1
                ]
                    |> List.map Tuple.first
                    |> Expect.equal (List.repeat 2 { current | explanation = Nothing })
        , Test.test "a fragment that is no page opens nothing" <|
            \() ->
                [ "/#filter", "/#1", "/#x+/wiki", "/#1++sheet" ]
                    |> List.filterMap (\href -> Url.fromString ("http://localhost" ++ href))
                    |> List.map (Address.fromUrl >> Address.beside)
                    |> Expect.equal [ Nothing, Nothing, Nothing, Nothing ]
        ]


{-| Where the browser is, and before it where it was, after any taps on a screen that is turned now and then.
-}
history : Fuzzer (NonEmpty Address)
history =
    Fuzz.list tap |> Fuzz.map (List.foldl visit ( Address.only Today, [] ))


tap : Fuzzer (Address -> Move)
tap =
    Fuzz.oneOf
        [ Fuzz.map2 (\isWide route -> Address.follow { isWide = isWide } route)
            Fuzz.bool
            (Fuzz.oneOfValues [ Today, Workouts, Workout (Id.fromString "fran"), Workout (Id.fromString "cindy"), Exercise (Id.fromString "burpee"), Article (Id.fromString "rx"), Settings, Clock ])
        , Fuzz.constant Address.close
        , sheet |> Fuzz.map (\opened address -> Address.openSheet opened address.screen address)
        , sheet |> Fuzz.map (\opened address -> Address.openSheet opened (Address.front address) address)
        , Fuzz.map Address.explain explanation
        , Fuzz.constant (\_ -> GoBack 1)
        ]


explanation : Fuzzer Explanation
explanation =
    Fuzz.oneOfValues Explanation.all


sheet : Fuzzer Sheet
sheet =
    Fuzz.oneOfValues [ FilterSheet, ChangeSheet, ClockQuestion ]


visit : (Address -> Move) -> NonEmpty Address -> NonEmpty Address
visit toMove (( current, before ) as visited) =
    case toMove current of
        Stay ->
            visited

        Push address ->
            ( address, current :: before )

        Replace address ->
            ( address, before )

        GoBack steps ->
            goBack steps visited


goBack : Int -> NonEmpty Address -> NonEmpty Address
goBack steps (( _, before ) as visited) =
    case ( steps, before ) of
        ( 0, _ ) ->
            visited

        ( _, [] ) ->
            visited

        ( _, last :: others ) ->
            goBack (steps - 1) ( last, others )
