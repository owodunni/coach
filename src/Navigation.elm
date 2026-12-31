module Navigation exposing (Going, Navigation, Pane(..), Step(..), Window, address, arrive, closeWhatIsOpen, endIntroduction, explain, follow, goBackTo, init, isClosing, isIntroducing, isLeaving, isWide, leave, leaveDeleted, openClock, openSheet, pageBeside, rename, replaceScreen, resize, screen, scroll, stayWith)

{-| Where you are in the app, and what you come back to. The browser keeps the history and reports each address, so
everything here says which steps it has to take.
-}

import Address exposing (Address, Beside(..), Move(..))
import Introduction.Step as Step
import Preferences.Explanation exposing (Explanation)
import Route exposing (Route)


type Navigation
    = Navigation State


type alias State =
    { startedAt : Route
    , address : Address
    , window : Window
    , scrolledTo : Panes Float
    , leftAt : List Left
    , closing : Closing
    , mayIntroduce : Bool
    }


type alias Window =
    { width : Int, height : Int }


type Pane
    = ScreenPane
    | PanelPane


type alias Panes a =
    { screen : a, panel : a }


{-| A page that you left, to go back to. A workout on it can have become a remix since, or its original again.
-}
type alias Left =
    { address : Address, became : Address, scrolledTo : Panes Float }


{-| The address says what is open: a sheet, or a page beside the screen. Closing it goes back in the
history, which takes a moment. Until then it stays, so that a tap does not land on what is under it,
and a second tap does not go back once more.
-}
type Closing
    = NotClosing
    | Closing
    | ClosingToReplaceScreen Route


type alias Going =
    ( Navigation, List Step )


type Step
    = PushUrl Address
    | ReplaceUrl Address
    | Back Int
    | ScrollTo Pane Float
    | FocusSidePanel
    | FocusIntroduction


{-| On your first launch, the introduction takes the place of Today. Who opens anything else, such as a link to a workout, gets
that. After a reload there may be nothing to go back to when a sheet closes, so it does not open.
-}
init : { window : Window, isFirstLaunch : Bool } -> Address -> Going
init { window, isFirstLaunch } at =
    let
        asked : Route
        asked =
            if isWideWindow window then
                at.screen

            else
                Address.front at

        start : Address
        start =
            Address.only
                (if isFirstLaunch && (asked == Route.Today || Route.isIntroduction asked) then
                    Route.Introduction Step.first

                 else
                    asked
                )

        ( shown, _ ) =
            show { hasClock = False }
                start
                { startedAt = start.screen
                , address = start
                , window = window
                , scrolledTo = { screen = 0, panel = 0 }
                , leftAt = []
                , closing = NotClosing
                , mayIntroduce = isFirstLaunch
                }
    in
    ( Navigation shown
    , if shown.address == at then
        []

      else
        [ ReplaceUrl shown.address ]
    )


address : Navigation -> Address
address (Navigation state) =
    state.address


isWide : Navigation -> Bool
isWide (Navigation { window }) =
    isWideWindow window


{-| Room for the rail and two pages. A phone on its side is as wide, but too low.
-}
isWideWindow : Window -> Bool
isWideWindow { width, height } =
    width >= 840 && height >= 480


{-| Android's keyboard only takes height. The field you type in must not move to another layout.
-}
resize : Window -> Navigation -> Navigation
resize window (Navigation state) =
    if window.width == state.window.width && window.height < state.window.height then
        Navigation state

    else
        Navigation { state | window = window }


screen : Navigation -> Route
screen (Navigation state) =
    if isWideWindow state.window then
        state.address.screen

    else
        Address.front state.address


pageBeside : Navigation -> Maybe Route
pageBeside (Navigation state) =
    case ( isWideWindow state.window, Address.beside state.address ) of
        ( True, Just (Page route) ) ->
            Just route

        _ ->
            Nothing


scroll : Pane -> Float -> Navigation -> Navigation
scroll pane y (Navigation ({ scrolledTo } as state)) =
    Navigation
        { state
            | scrolledTo =
                case pane of
                    ScreenPane ->
                        { scrolledTo | screen = y }

                    PanelPane ->
                        { scrolledTo | panel = y }
        }


isIntroducing : Navigation -> Bool
isIntroducing (Navigation state) =
    Route.isIntroduction state.address.screen


isClosing : Navigation -> Bool
isClosing (Navigation { closing }) =
    closing /= NotClosing


{-| Not when the browser reports the address you are at, which `Back` does first, and not on the way to a screen that takes the
place of this one.
-}
isLeaving : { next : Address } -> Navigation -> Bool
isLeaving { next } (Navigation state) =
    case state.closing of
        ClosingToReplaceScreen _ ->
            False

        Closing ->
            next /= state.address

        NotClosing ->
            next /= state.address


{-| Going back can lead to something of your own that you deleted. Then it goes back once more.
-}
arrive : { hasClock : Bool, isGone : Route -> Bool } -> Address -> Navigation -> Going
arrive context next (Navigation state) =
    Tuple.mapFirst Navigation <|
        if next == state.address then
            show context next state

        else
            case state.closing of
                ClosingToReplaceScreen replacement ->
                    ( { state | address = next, closing = NotClosing, leftAt = List.drop 1 state.leftAt }, [ ReplaceUrl (Address.only replacement) ] )

                Closing ->
                    arriveWhereItIsNow context next { state | closing = NotClosing }

                NotClosing ->
                    arriveWhereItIsNow context next state


{-| Whatever is pushed puts the address it leaves on top, so only going back finds its own there.
-}
arriveWhereItIsNow : { hasClock : Bool, isGone : Route -> Bool } -> Address -> State -> ( State, List Step )
arriveWhereItIsNow context next state =
    case state.leftAt of
        left :: others ->
            if left.address == next && left.became /= next then
                arriveAt context left.became { state | leftAt = { left | address = left.became } :: others }
                    |> Tuple.mapSecond (\steps -> steps ++ [ ReplaceUrl left.became ])

            else
                arriveAt context next state

        [] ->
            arriveAt context next state


arriveAt : { hasClock : Bool, isGone : Route -> Bool } -> Address -> State -> ( State, List Step )
arriveAt { hasClock, isGone } next state =
    let
        ( shown, steps ) =
            show { hasClock = hasClock } next state
                |> scrollBackFrom state
    in
    ( shown
    , if isGone next.screen || isGone (Address.front next) then
        [ Back 1 ]

      else if isWideWindow shown.window && Address.beside next /= Nothing && Address.beside next /= Address.beside state.address then
        steps ++ [ FocusSidePanel ]

      else if Route.isIntroduction shown.address.screen then
        steps ++ [ FocusIntroduction ]

      else
        steps
    )


scrollBackFrom : State -> ( State, List Step ) -> ( State, List Step )
scrollBackFrom before ( state, steps ) =
    let
        ( leftHere, leftAt ) =
            case state.leftAt of
                left :: others ->
                    if left.address == state.address then
                        ( Just left.scrolledTo, others )

                    else
                        ( Nothing, state.leftAt )

                [] ->
                    ( Nothing, [] )

        scrollPane : Pane -> Bool -> Float -> Maybe Float -> ( Float, List Step )
        scrollPane pane isSamePage scrolledTo left =
            case ( isSamePage, left ) of
                ( True, _ ) ->
                    ( scrolledTo, [] )

                ( False, Just y ) ->
                    ( y, [ ScrollTo pane y ] )

                ( False, Nothing ) ->
                    ( 0, [] )

        isSame : (Navigation -> a) -> Bool
        isSame of_ =
            of_ (Navigation before) == of_ (Navigation state)

        ( screenAt, scrollScreen ) =
            scrollPane ScreenPane (isSame screen) state.scrolledTo.screen (Maybe.map .screen leftHere)

        ( panelAt, scrollPanel ) =
            scrollPane PanelPane (isSame pageBeside) state.scrolledTo.panel (Maybe.map .panel leftHere)
    in
    ( { state | leftAt = leftAt, scrolledTo = { screen = screenAt, panel = panelAt } }
    , steps ++ scrollScreen ++ scrollPanel
    )


{-| The clock's address means nothing without a clock, as after a reload. Neither does that of the introduction once it is
over, as when you go forward again.
-}
show : { context | hasClock : Bool } -> Address -> State -> ( State, List Step )
show { hasClock } next state =
    if (next.screen == Route.Clock && not hasClock) || (Route.isIntroduction next.screen && not state.mayIntroduce) then
        ( { state | address = Address.only Route.Today, mayIntroduce = False }, [ ReplaceUrl (Address.only Route.Today) ] )

    else
        ( { state | address = next, mayIntroduce = Route.isIntroduction next.screen }, [] )


follow : Route -> Navigation -> Going
follow route navigation =
    move (Address.follow { isWide = isWide navigation } route) navigation


openSheet : Address.Sheet -> Route -> Navigation -> Going
openSheet sheet route =
    move (Address.openSheet sheet route)


explain : Explanation -> Navigation -> Going
explain explanation =
    move (Address.explain explanation)


openClock : Navigation -> Going
openClock =
    move (\_ -> Push (Address.only Route.Clock))


closeWhatIsOpen : Navigation -> Going
closeWhatIsOpen =
    move Address.close


leave : Navigation -> Going
leave =
    move (\at -> GoBack (Address.stepsToScreen at + 1))


{-| Today takes the place of its first step, so that going back does not lead into it again.
-}
endIntroduction : Navigation -> Going
endIntroduction ((Navigation state) as navigation) =
    if isClosing navigation then
        ( navigation, [] )

    else
        case List.length state.leftAt of
            0 ->
                replaceScreen Route.Today navigation

            steps ->
                goBack steps { state | closing = ClosingToReplaceScreen Route.Today }


{-| Only when the app started on the page, there may be nothing to go back to.
-}
leaveDeleted : Route -> { list : Route } -> Navigation -> Going
leaveDeleted route { list } ((Navigation state) as navigation) =
    if state.address.screen /= route then
        move (\_ -> GoBack 1) navigation

    else if state.startedAt == route then
        replaceScreen list navigation

    else
        leave navigation


goBackTo : (Address -> Bool) -> { otherwise : Navigation -> Going } -> Navigation -> Going
goBackTo isIt { otherwise } ((Navigation state) as navigation) =
    case List.indexedMap (\index { became } -> ( index + 1, isIt became )) state.leftAt |> List.filter Tuple.second of
        ( steps, _ ) :: _ ->
            move (\_ -> GoBack steps) navigation

        [] ->
            otherwise navigation


{-| A swipe closes a sheet several times, and must go back only once.
-}
move : (Address -> Move) -> Navigation -> Going
move toMove ((Navigation state) as navigation) =
    case toMove state.address of
        Stay ->
            ( navigation, [] )

        Push next ->
            ( Navigation { state | leftAt = { address = state.address, became = state.address, scrolledTo = state.scrolledTo } :: state.leftAt }, [ PushUrl next ] )

        Replace next ->
            ( navigation, [ ReplaceUrl next ] )

        GoBack steps ->
            if isClosing navigation then
                ( navigation, [] )

            else
                goBack steps { state | closing = Closing }


goBack : Int -> State -> Going
goBack steps state =
    ( Navigation { state | leftAt = List.drop (steps - 1) state.leftAt }, [ Back steps ] )


replaceScreen : Route -> Navigation -> Going
replaceScreen next (Navigation state) =
    let
        started : State
        started =
            if state.startedAt == state.address.screen then
                { state | startedAt = next }

            else
                state
    in
    case Address.stepsToScreen state.address of
        0 ->
            ( Navigation started, [ ReplaceUrl (Address.only next) ] )

        steps ->
            goBack steps { started | closing = ClosingToReplaceScreen next }


{-| Where you were, not where you are: `stayWith` does that.
-}
rename : (Route -> Route) -> Navigation -> Navigation
rename change (Navigation state) =
    Navigation
        { state
            | leftAt = List.map (\left -> { left | became = Address.map change left.became }) state.leftAt
            , startedAt =
                if state.startedAt == state.address.screen then
                    state.startedAt

                else
                    change state.startedAt
        }


stayWith : (Route -> Route) -> Navigation -> Going
stayWith change (Navigation state) =
    let
        renamed : Address
        renamed =
            Address.map change state.address
    in
    if renamed == state.address then
        ( Navigation state, [] )

    else
        ( Navigation { state | address = renamed, startedAt = change state.startedAt }, [ ReplaceUrl renamed ] )
