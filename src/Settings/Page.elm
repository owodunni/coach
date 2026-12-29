module Settings.Page exposing (Actions, view, viewEquipment)

import Builds.Running as Running exposing (Build, Preview, Running)
import Date exposing (Date)
import Exercises.Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Route exposing (Route)
import Settings.Look as Look exposing (Appearance(..), Look, Theme)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Link as Link
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Workout exposing (Workout)


type alias Actions msg =
    { onChooseLook : Look -> msg
    , onNextDay : msg
    , onBackToToday : msg
    , onLeavePreview : msg
    , onOpenPreview : String -> msg
    , onForgetPreview : String -> msg
    }


{-| What `Main` knows. The day is only for a preview, which can go to the days ahead.
-}
type alias Now =
    { equipment : List Equipment, date : Maybe Date, isAhead : Bool, hasClock : Bool, workoutOfTheDay : Maybe Workout }


view : Links Route -> Actions msg -> Now -> Look -> Maybe Running -> Html msg
view links actions now look running =
    Screen.view (Html.text "Settings")
        (viewEquipmentLink now.equipment
            :: viewAppearances actions look
            :: viewThemes actions look
            :: viewRunning links actions now look running
        )


viewEquipmentLink : List Equipment -> Html msg
viewEquipmentLink equipment =
    RowList.view
        [ RowList.linkWithArrow
            { title = equipmentTitle
            , detail =
                if List.isEmpty equipment then
                    "No equipment"

                else
                    equipment |> List.map .name |> String.join ", "
            , href = Route.toHref Route.Equipment
            }
        ]


viewEquipment : Links Route -> Html msg -> Html msg
viewEquipment links choices =
    Screen.view (LinkedText.viewTitle links (Word.definition Glossary.equipment) equipmentTitle)
        [ Html.p [] (LinkedText.view links "Check what you have, and the workout of the day goes by it. The filter has the same list.")
        , choices
        ]


equipmentTitle : String
equipmentTitle =
    "Equipment you have"


viewAppearances : Actions msg -> Look -> Html msg
viewAppearances { onChooseLook } look =
    viewGroup "Appearance"
        (Html.div [ Attr.class "grid grid-cols-3 gap-2" ]
            (List.map
                (\appearance -> viewAppearance { chosen = appearance == look.appearance, onPress = onChooseLook { look | appearance = appearance } } appearance)
                Look.allAppearances
            )
        )


viewAppearance : { chosen : Bool, onPress : msg } -> Appearance -> Html msg
viewAppearance option appearance =
    let
        ( name, sample ) =
            case appearance of
                FollowSystem ->
                    ( "Follow system", Attr.class "material-card" )

                Light ->
                    ( "Light", Attr.class "sample-light" )

                Dark ->
                    ( "Dark", Attr.class "sample-dark" )
    in
    viewSample option
        [ Attr.class "relative min-h-20 px-1 text-button", sample ]
        [ Html.text name
        , Optional.when option.chosen
            (Html.span [ Attr.class "absolute top-1 left-1 material-count rounded-count" ] [ Icon.check ])
        ]


viewThemes : Actions msg -> Look -> Html msg
viewThemes { onChooseLook } look =
    viewGroup ("Theme · " ++ Look.themeName look.theme)
        -- As wide as the screen, so that the last swatch peeks in from its edge.
        (Html.div [ Attr.class "-mx-4 flex overflow-x-auto px-4 py-1" ]
            (List.map
                (\theme -> viewSwatch { chosen = theme == look.theme, onPress = onChooseLook { look | theme = theme } } theme)
                Look.allThemes
            )
        )


viewSwatch : { chosen : Bool, onPress : msg } -> Theme -> Html msg
viewSwatch option theme =
    viewSample option
        [ Attr.class "size-15 shrink-0 p-1.5", Attr.attribute "aria-label" (Look.themeName theme) ]
        [ Html.span
            [ Attr.class "block size-full rounded-swatch sample-theme"
            , Attr.attribute "data-theme" (Look.themeId theme)
            ]
            []
        ]


viewGroup : String -> Html msg -> Html msg
viewGroup title samples =
    Html.fieldset [ Attr.class "min-w-0" ]
        [ Html.legend [ Attr.class "mb-1 text-subsection" ] [ Html.text title ], samples ]


viewSample : { chosen : Bool, onPress : msg } -> List (Html.Attribute msg) -> List (Html msg) -> Html msg
viewSample { chosen, onPress } attributes =
    Html.button
        (Attr.type_ "button"
            :: Choice.pressed chosen
            :: Attr.class "cursor-pointer rounded-sample"
            :: Attr.class
                (if chosen then
                    "chosen-ring"

                 else
                    ""
                )
            :: Events.onClick onPress
            :: attributes
        )


viewRunning : Links Route -> Actions msg -> Now -> Look -> Maybe Running -> List (Html msg)
viewRunning links actions now look running =
    case running of
        Nothing ->
            [ Screen.message [ Html.text "This build does not know which commit it is from." ] ]

        Just { webApp, apk, preview, otherPreviews } ->
            List.filterMap identity
                [ Maybe.map (viewPreview actions look) preview
                , preview |> Maybe.andThen (\_ -> now.date) |> Maybe.map (viewDaysAhead links actions now)
                , viewOtherPreviews actions otherPreviews
                , Just (viewBuild "Web app" (LinkedText.view links "The screens. They update by themselves, and so do the workouts.") webApp [])
                , Maybe.map viewApk apk
                ]


viewPreview : Actions msg -> Look -> Preview -> Html msg
viewPreview { onLeavePreview, onChooseLook } look preview =
    Screen.card
        [ Html.div [ Attr.class "flex items-center justify-between gap-4" ]
            [ Html.h2 [ Attr.class "text-card-title" ] [ Html.text "Preview" ]
            , Optional.when preview.canBeLeft
                (Button.close { label = "Leave the preview", onPress = onLeavePreview })
            ]
        , Html.p [ Attr.class "break-words" ] [ Html.text ("You are trying “" ++ preview.name ++ "”.") ]
        , Link.external { label = "Pull request", href = Running.pullRequestUrl preview }
        , Choice.view
            { title = Html.text "Look of"
            , options =
                List.map
                    (\platform -> { label = Look.platformName platform, chosen = platform == look.platform, onPress = onChooseLook { look | platform = platform } })
                    Look.allPlatforms
            }
        ]


{-| To get a feel for how the workout of the day changes, without waiting for it.
-}
viewDaysAhead : Links Route -> Actions msg -> Now -> Date -> Html msg
viewDaysAhead links { onNextDay, onBackToToday } { isAhead, hasClock, workoutOfTheDay } date =
    Screen.card
        [ Html.h2 [ Attr.class "text-card-title" ] [ Html.text "Days ahead" ]
        , Html.p [] (LinkedText.view links "See the workout of the day of the days to come. The history and the results of those days are not saved.")
        , RowList.view
            [ RowList.linkWithArrow
                { title = Date.format "EEEE d MMMM" date
                , detail = workoutOfTheDay |> Maybe.map .name |> Maybe.withDefault "No workout fits"
                , href = Route.toHref Route.Today
                }
            ]
        , if hasClock then
            -- What it saves belongs to the day it was started on.
            Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links "Stop the clock to go to another day.")

          else
            Html.div [ Attr.class "grid gap-2" ]
                [ Button.secondary { label = "Next day", onPress = onNextDay }
                , Optional.when isAhead (Button.secondary { label = "Back to today", onPress = onBackToToday })
                ]
        ]


viewOtherPreviews : Actions msg -> List String -> Maybe (Html msg)
viewOtherPreviews { onOpenPreview, onForgetPreview } names =
    if List.isEmpty names then
        Nothing

    else
        Just
            (Screen.card
                [ Html.h2 [ Attr.class "text-card-title" ] [ Html.text "Opened previews" ]
                , Html.ul [ Attr.class "flex flex-col gap-2" ]
                    (List.map
                        (\name ->
                            Html.li [ Attr.class "flex items-center justify-between gap-2" ]
                                [ Html.button
                                    [ Attr.type_ "button"
                                    , Attr.class "min-h-11 min-w-0 flex-1 cursor-pointer break-words text-left link-action"
                                    , Events.onClick (onOpenPreview name)
                                    ]
                                    [ Html.text name ]
                                , Button.close { label = "Forget " ++ name, onPress = onForgetPreview name }
                                ]
                        )
                        names
                    )
                ]
            )


viewApk : Build -> Html msg
viewApk build =
    viewBuild "Android app"
        [ Html.text "What you installed. It runs the web app." ]
        build
        [ ( "Native code from", viewCommit build.nativeCommit ) ]


viewBuild : String -> List (Html msg) -> Build -> List ( String, Html msg ) -> Html msg
viewBuild title explanation build more =
    Html.section []
        [ Html.h2 [ Attr.class "text-subsection" ] [ Html.text title ]
        , Html.p [ Attr.class "mb-2 text-detail text-ink-soft" ] explanation
        , RowList.view
            ([ ( "Commit", viewCommit build.commit )
             , ( "Date", Html.text (Date.toIsoString build.date) )
             ]
                ++ more
                |> List.map (\( name, value ) -> RowList.fact { name = Html.text name, value = value })
            )
        ]


viewCommit : String -> Html msg
viewCommit commit =
    Link.external { label = String.left 7 commit, href = Running.commitUrl commit }
