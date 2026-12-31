module NavigationTest exposing (suite)

import Address exposing (Address, Sheet(..))
import Expect
import Fuzz exposing (Fuzzer)
import Id
import Introduction.Step as Step
import Navigation exposing (Going, Navigation, Pane(..), Step(..))
import NonEmpty exposing (NonEmpty)
import Preferences.Explanation as Explanation
import Route exposing (Route(..))
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Navigation"
        [ Test.fuzz visits "is always where the browser is, and ready for the next tap" <|
            \{ navigation, history } ->
                ( Navigation.address navigation, Navigation.isClosing navigation )
                    |> Expect.equal ( Tuple.first history, False )
        , Test.fuzz2 visits (Fuzz.floatRange 1 5000) "comes back to where a page was scrolled to" <|
            \visited y ->
                let
                    closed : Visited
                    closed =
                        visited |> tap Navigation.closeWhatIsOpen |> tap Navigation.closeWhatIsOpen

                    scrolled : Visited
                    scrolled =
                        { closed | navigation = Navigation.scroll ScreenPane y closed.navigation }
                in
                scrolled
                    |> tap (Navigation.follow (Article (Id.fromString "scrolled")))
                    |> tap goBackOnce
                    |> .navigation
                    |> Expect.equal scrolled.navigation
        , Test.fuzz visits "a swipe that closes a sheet twice goes back once" <|
            \visited ->
                let
                    ( closing, _ ) =
                        (tap (Navigation.openSheet FilterSheet Today) visited).navigation |> Navigation.closeWhatIsOpen
                in
                Navigation.closeWhatIsOpen closing |> Expect.equal ( closing, [] )
        , Test.fuzz visits "a screen that takes the place of another closes what is open first" <|
            \visited ->
                visited
                    |> tap (Navigation.openSheet FilterSheet (Navigation.address visited.navigation).screen)
                    |> tap (Navigation.replaceScreen (Block (Id.fromString "new")))
                    |> .navigation
                    |> Navigation.address
                    |> Expect.equal (Address.only (Block (Id.fromString "new")))
        , Test.fuzz visits "never stays on a page that is gone" <|
            \visited ->
                visited
                    |> tap (Navigation.follow gone)
                    |> tap (Navigation.follow Settings)
                    |> without gone (tap goBackOnce)
                    |> .navigation
                    |> Navigation.address
                    |> Address.front
                    |> Expect.notEqual gone
        , Test.fuzz (Fuzz.listOfLengthBetween 0 12 (Fuzz.oneOfValues [ nextStep, goBackOnce ])) "the introduction leaves nothing to go back or forward to" <|
            \taps ->
                let
                    closed : Visited
                    closed =
                        List.foldl tap introduced taps |> tap Navigation.endIntroduction
                in
                ( closed.history
                , report { closed | history = ( Address.only (Introduction Step.Exercises), [ Address.only Today ] ) } |> .history |> Tuple.first
                )
                    |> Expect.equal ( ( Address.only Today, [] ), Address.only Today )
        , Test.test "a link to a workout goes before the introduction, which does not come after it" <|
            \() ->
                Navigation.init firstLaunch (Address.only (Workout (Id.fromString "fran")))
                    |> Expect.all
                        [ Tuple.first >> Navigation.screen >> Expect.equal (Workout (Id.fromString "fran"))
                        , Tuple.first >> Navigation.arrive { hasClock = False, isGone = always False } (Address.only Today) >> Tuple.first >> Navigation.screen >> Expect.equal Today
                        ]
        ]


firstLaunch : { window : Navigation.Window, isFirstLaunch : Bool }
firstLaunch =
    { window = { width = 400, height = 800 }, isFirstLaunch = True }


introduced : Visited
introduced =
    { navigation = Navigation.init firstLaunch (Address.only Today) |> Tuple.first
    , history = ( Address.only (Introduction Step.first), [] )
    , isGone = always False
    }


nextStep : Navigation -> Going
nextStep navigation =
    Step.all
        |> List.filter (\step -> Navigation.screen navigation == Introduction step)
        |> List.filterMap Step.after
        |> List.head
        |> Maybe.map (\step -> Navigation.follow (Introduction step) navigation)
        |> Maybe.withDefault ( navigation, [] )


gone : Route
gone =
    Workout (Id.fromString "own-1")


type alias Visited =
    { navigation : Navigation, history : NonEmpty Address, isGone : Route -> Bool }


without : Route -> (Visited -> Visited) -> Visited -> Visited
without route change visited =
    change { visited | isGone = (==) route }


visits : Fuzzer Visited
visits =
    Fuzz.map2 (\width -> List.foldl tap (opened width))
        (Fuzz.oneOfValues [ 400, 1200 ])
        (Fuzz.listOfLengthBetween 0 12 someTap)


opened : Int -> Visited
opened width =
    { navigation = Navigation.init { window = { width = width, height = 800 }, isFirstLaunch = False } (Address.only Today) |> Tuple.first
    , history = ( Address.only Today, [] )
    , isGone = always False
    }


someTap : Fuzzer (Navigation -> Going)
someTap =
    Fuzz.oneOf
        [ Fuzz.oneOfValues [ Today, Workouts, Workout (Id.fromString "fran"), Exercise (Id.fromString "burpee"), Article (Id.fromString "rx"), Settings ] |> Fuzz.map Navigation.follow
        , Fuzz.oneOfValues [ FilterSheet, ChangeSheet, ClockQuestion ] |> Fuzz.map (\sheet navigation -> Navigation.openSheet sheet (Navigation.address navigation).screen navigation)
        , Fuzz.oneOfValues Explanation.all |> Fuzz.map Navigation.explain
        , Fuzz.constant (unless ((==) Clock) Navigation.openClock)
        , Fuzz.constant Navigation.closeWhatIsOpen
        , Fuzz.constant (unless ((==) Today) (Navigation.goBackTo ((==) (Address.only Today)) { otherwise = Navigation.follow Today }))
        ]


{-| As with Android's back button, which the app only hears about when the browser reports where it is.
-}
goBackOnce : Navigation -> Going
goBackOnce navigation =
    ( navigation, [ Back 1 ] )


unless : (Route -> Bool) -> (Navigation -> Going) -> Navigation -> Going
unless isScreen to navigation =
    if isScreen (Navigation.address navigation).screen then
        ( navigation, [] )

    else
        to navigation


tap : (Navigation -> Going) -> Visited -> Visited
tap to visited =
    let
        ( navigation, steps ) =
            to visited.navigation
    in
    List.foldl take { visited | navigation = navigation } steps


{-| The browser reports the address it is leaving first.
-}
take : Step -> Visited -> Visited
take step visited =
    case ( step, visited.history ) of
        ( PushUrl address, ( current, before ) ) ->
            report { visited | history = ( address, current :: before ) }

        ( ReplaceUrl address, ( _, before ) ) ->
            report { visited | history = ( address, before ) }

        ( Back steps, ( current, before ) ) ->
            report { visited | history = List.drop steps (current :: before) |> NonEmpty.fromList |> Maybe.withDefault visited.history }

        ( ScrollTo _ _, _ ) ->
            visited

        ( FocusSidePanel, _ ) ->
            visited

        ( FocusIntroduction, _ ) ->
            visited


report : Visited -> Visited
report visited =
    tap (Navigation.arrive { hasClock = True, isGone = visited.isGone } (Navigation.address visited.navigation)) visited
        |> tap (Navigation.arrive { hasClock = True, isGone = visited.isGone } (Tuple.first visited.history))
