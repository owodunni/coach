module Frame exposing (Parts, paneId, sidePanelId, view)

{-| What is around a screen: the tabs or the rail, the corners, the side panel, and the bar at the bottom.
-}

import Address exposing (Address, Beside(..))
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Html.Keyed as Keyed
import Introduction.Step as Step
import Json.Decode as Decode exposing (Decoder)
import Navigation exposing (Navigation, Pane(..))
import Route exposing (Route)
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Optional as Optional
import UI.Sheet as Sheet


type alias Parts msg =
    { onScroll : Pane -> Float -> msg
    , onBack : msg
    , onClose : msg
    , onProfile : msg
    , isOnHero : Route -> Bool
    , clockColours : Html.Attribute msg
    , viewScreen : Route -> Html msg
    , viewActions : Route -> List (Html msg)
    , viewSheet : Sheet.Place -> Html msg
    , explanation : Html msg
    , toast : Html msg
    , aboveTabs : List (Html msg)
    }


view : Parts msg -> Navigation -> List (Html msg)
view parts navigation =
    let
        screen : Route
        screen =
            Navigation.screen navigation

        around : { rail : Html msg, panel : Html msg, sheet : Html msg, tabs : Html msg }
        around =
            if Navigation.isIntroducing navigation then
                { rail = Html.text "", panel = Html.text "", sheet = Html.text "", tabs = Html.text "" }

            else if Navigation.isWide navigation then
                { rail = viewRail parts (Navigation.address navigation), panel = viewSidePanel parts navigation, sheet = Html.text "", tabs = Html.text "" }

            else
                { rail = Html.text "", panel = Html.text "", sheet = parts.viewSheet Sheet.OverScreen, tabs = viewTabs screen }
    in
    [ if screen == Route.Clock then
        Html.text ""

      else
        viewBehindStatusBar parts screen
    , Html.div
        (Attr.class "flex min-h-0 flex-1 overflow-clip"
            :: (if screen == Route.Clock then
                    [ Attr.class "safe-area", parts.clockColours ]

                else
                    [ Attr.class "safe-area-sides" ]
               )
        )
        [ around.rail
        , Html.div
            [ Attr.class "flex min-w-0 flex-1 flex-col"
            , Attr.class
                (if hasPrimaryBeside navigation then
                    "primary-beside"

                 else
                    ""
                )
            ]
            [ viewPage parts navigation ScreenPane screen, parts.toast ]
        , around.panel
        ]
    , around.sheet
    , parts.explanation
    , if screen == Route.Clock then
        -- Stays in the page, because ios.ts measures it.
        Html.div [ Attr.id barId, Attr.hidden True ] []

      else
        Html.div
            [ Attr.id barId
            , Attr.class "material-bar"
            , Attr.class
                (if Navigation.isWide navigation || Navigation.isIntroducing navigation then
                    "below-rail"

                 else
                    ""
                )
            ]
            (parts.aboveTabs ++ [ around.tabs ])
    ]


{-| Keyed around what scrolls, so that every new page starts at its top.
-}
viewPage : Parts msg -> Navigation -> Pane -> Route -> Html msg
viewPage parts navigation pane route =
    let
        ( corners, landmark ) =
            case pane of
                ScreenPane ->
                    ( viewCorners parts navigation route, Html.main_ )

                PanelPane ->
                    ( viewPanelCorners parts navigation route, Html.div )
    in
    Keyed.node "div"
        [ Attr.class "flex min-h-0 flex-1 flex-col pane" ]
        [ ( Route.toHref route
          , Html.div
                [ Attr.id (paneId pane)
                , Attr.class "min-h-0 flex-1 scroll-pt-16 overflow-x-hidden overflow-y-auto"
                , Events.on "pointerdown" (scrolledFrom parts navigation pane)

                -- Without a finger or a mouse, as with a keyboard or a screen reader.
                , Events.on "scrollend" (scrolledFrom parts navigation pane)
                ]
                [ Html.div
                    [ Attr.class "flex min-h-full flex-col"
                    , Attr.attribute "data-screen"
                        (if isFirstOfTab route then
                            "first"

                         else
                            "opened"
                        )
                    ]
                    [ corners, landmark [ Attr.class "flex flex-1 flex-col" ] [ parts.viewScreen route ] ]
                ]
          )
        ]


paneId : Pane -> String
paneId pane =
    case pane of
        ScreenPane ->
            "screen"

        PanelPane ->
            "panel"


{-| Silent when nothing moved: a message just before a tap delays what the tap saves.
-}
scrolledFrom : Parts msg -> Navigation -> Pane -> Decoder msg
scrolledFrom { onScroll } navigation pane =
    Decode.at [ "currentTarget", "scrollTop" ] Decode.float
        |> Decode.andThen
            (\y ->
                if Navigation.scroll pane y navigation == navigation then
                    Decode.fail "It did not scroll."

                else
                    Decode.succeed (onScroll pane y)
            )


{-| Two buttons that both say "Start workout" would look the same. The one you opened last counts.
-}
hasPrimaryBeside : Navigation -> Bool
hasPrimaryBeside navigation =
    Navigation.pageBeside navigation |> Maybe.map Route.isWorkout |> Maybe.withDefault False


viewSidePanel : Parts msg -> Navigation -> Html msg
viewSidePanel parts navigation =
    let
        panel : List (Html msg) -> Html msg
        panel =
            Html.aside [ Attr.id sidePanelId, Attr.tabindex -1, Attr.attribute "aria-label" "Side panel", Attr.class "flex w-96 shrink-0 flex-col material-side-panel rounded-side-panel" ]
    in
    case Address.beside (Navigation.address navigation) of
        Nothing ->
            Html.text ""

        Just (Page route) ->
            panel [ viewPage parts navigation PanelPane route ]

        Just (SheetOfScreen _) ->
            panel [ parts.viewSheet Sheet.InSidePanel ]

        Just (SheetOfPage _ _) ->
            panel [ parts.viewSheet Sheet.InSidePanel ]


sidePanelId : String
sidePanelId =
    "side-panel"


{-| UI/ios.ts looks for it.
-}
barId : String
barId =
    "bar"


{-| On a wide screen the profile is in the rail. It leads to the settings itself.
-}
viewCorners : Parts msg -> Navigation -> Route -> Html msg
viewCorners parts navigation route =
    if route == Route.Clock then
        Html.text ""

    else
        viewInCorners parts
            route
            (Optional.unless (isFirstOfTab route || route == Route.Introduction Step.first)
                (viewBack parts)
            )
            (parts.viewActions route
                ++ [ Optional.unless (Navigation.isWide navigation || Route.isIntroduction route || route == Route.Profile || route == Route.Settings)
                        (Link.icon { label = "Profile", icon = Icon.profile, href = Route.toHref Route.Profile })
                   ]
            )


{-| Going back from the first page would only close the panel.
-}
viewPanelCorners : Parts msg -> Navigation -> Route -> Html msg
viewPanelCorners parts navigation route =
    viewInCorners parts
        route
        (Optional.when (Address.stepsBeside (Navigation.address navigation) > 1)
            (viewBack parts)
        )
        (parts.viewActions route
            ++ [ Button.icon { label = "Close", icon = Html.span [ Attr.class "text-icon" ] [ Icon.close ], onPress = parts.onClose } ]
        )


viewBack : Parts msg -> Html msg
viewBack { onBack } =
    Button.icon { label = "Back", icon = Icon.back, onPress = onBack }


viewInCorners : { parts | isOnHero : Route -> Bool } -> Route -> Html msg -> List (Html msg) -> Html msg
viewInCorners { isOnHero } route left right =
    Html.header
        [ Attr.class "mx-auto w-full max-w-page toolbar"
        , Attr.class
            (if isOnHero route then
                "text-on-hero"

             else
                "text-ink"
            )
        ]
        [ Html.div [ Attr.class "left-1 toolbar-group material-floating rounded-floating" ] [ left ]
        , Html.div [ Attr.class "right-1 toolbar-group material-floating rounded-floating" ] right
        ]


{-| Stays when the screen scrolls, so that no text runs through the time and the icons of the phone.
-}
viewBehindStatusBar : { parts | isOnHero : Route -> Bool } -> Route -> Html msg
viewBehindStatusBar { isOnHero } route =
    Html.div
        [ Attr.class "h-status-bar shrink-0"
        , Attr.class
            (if isOnHero route then
                "bg-hero"

             else
                "bg-surface"
            )
        ]
        []


{-| The tabs of a wide screen, beside it.
-}
viewRail : Parts msg -> Address -> Html msg
viewRail parts address =
    Html.nav [ Attr.class "w-20 shrink-0 items-center gap-3 overflow-y-auto py-3 tab-rail material-floating rounded-floating" ]
        [ Html.div [ Attr.class "flex flex-1 flex-col gap-1 self-stretch" ] (List.map (viewRailTab address.screen) tabs)
        , viewProfileOpener parts address
        ]


viewProfileOpener : Parts msg -> Address -> Html msg
viewProfileOpener parts address =
    if address.screen == Route.Profile then
        Html.text ""

    else
        Button.opener
            { label = "Profile"
            , icon = Icon.profile
            , isOpen = Address.beside address == Just (Page Route.Profile)
            , onOpen = parts.onProfile
            , onClose = parts.onClose
            }


type alias Tab msg =
    { route : Route, label : String, icon : Html msg }


tabs : List (Tab msg)
tabs =
    [ { route = Route.Today, label = "Today", icon = Icon.calendar }
    , { route = Route.Workouts, label = "Workouts", icon = Icon.clipboard }
    , { route = Route.Timer, label = "Timer", icon = Icon.stopwatch }
    , { route = Route.Library, label = "Exercises", icon = Icon.dumbbell }
    ]


viewTabs : Route -> Html msg
viewTabs current =
    Html.nav [ Attr.class "tab-bar material-floating rounded-floating" ] (List.map (viewTab current) tabs)


viewTab : Route -> Tab msg -> Html msg
viewTab current tab =
    let
        ( look, state ) =
            lookOfTab current tab
    in
    Html.a (Attr.href (Route.toHref tab.route) :: Attr.class "flex min-h-tab flex-1 items-center justify-center" :: state)
        [ Html.span [ Attr.class "flex w-full flex-col items-center py-1.5 rounded-tab", look ] [ tab.icon, Html.span [ Attr.class "text-tab" ] [ Html.text tab.label ] ] ]


viewRailTab : Route -> Tab msg -> Html msg
viewRailTab current tab =
    let
        ( look, state ) =
            lookOfTab current tab
    in
    Html.a (Attr.href (Route.toHref tab.route) :: Attr.class "flex min-h-tab shrink-0 flex-col items-center justify-center gap-1" :: state)
        [ Html.span [ Attr.class "rounded-tab px-4 py-1", look ] [ tab.icon ]
        , Html.span [ Attr.class "text-tab" ] [ Html.text tab.label ]
        ]


lookOfTab : Route -> Tab msg -> ( Html.Attribute msg, List (Html.Attribute msg) )
lookOfTab current { route } =
    if tabOf current == Just route then
        ( Attr.class "tab-chosen", [ Attr.attribute "aria-current" "page" ] )

    else
        ( Attr.class
            -- The colours of the clock have only one for what is on them.
            (if current == Route.Clock then
                ""

             else
                "text-ink-soft"
            )
        , []
        )


isFirstOfTab : Route -> Bool
isFirstOfTab route =
    tabOf route == Just route


{-| The profile and the settings have no tab: you reach them from inside the other screens.
-}
tabOf : Route -> Maybe Route
tabOf route =
    case route of
        Route.Today ->
            Just Route.Today

        Route.Workouts ->
            Just Route.Workouts

        Route.Workout _ ->
            Just Route.Workouts

        Route.WorkoutExercise _ ->
            Just Route.Workouts

        Route.Blocks ->
            Just Route.Workouts

        Route.Block _ ->
            Just Route.Workouts

        Route.Timer ->
            Just Route.Timer

        Route.Library ->
            Just Route.Library

        Route.Exercise _ ->
            Just Route.Library

        Route.Wiki ->
            Just Route.Library

        Route.Article _ ->
            Just Route.Library

        Route.Profile ->
            Nothing

        Route.Settings ->
            Nothing

        Route.Equipment ->
            Nothing

        Route.Clock ->
            Nothing

        Route.Introduction _ ->
            Nothing
