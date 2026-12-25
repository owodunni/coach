module Settings.Page exposing (Actions, view, viewEquipment, viewLook)

import Builds.Running as Running exposing (Build, Preview, Running)
import Date
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Route exposing (Route)
import Settings.Look as Look exposing (Appearance(..), Look, Theme)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Link as Link
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)


type alias Actions msg =
    { onChooseLook : Look -> msg
    , onLeavePreview : msg
    , onOpenPreview : String -> msg
    , onForgetPreview : String -> msg
    }


view : Links Route -> Actions msg -> { equipment : String } -> Look -> Maybe Running -> Html msg
view links actions { equipment } look running =
    Screen.view (Html.text "Settings")
        (RowList.links [ { title = equipmentTitle, detail = equipment, href = Route.toHref Route.Equipment } ]
            :: viewAppearances actions.onChooseLook look
            :: viewThemes
                -- As wide as the screen, so that the last swatch peeks in from its edge.
                (Attr.class "-mx-4 overflow-x-auto px-4 py-1")
                actions.onChooseLook
                look
            :: viewRunning links actions running
        )


viewEquipment : Links Route -> Html msg -> Html msg
viewEquipment links choices =
    Screen.view (Html.text equipmentTitle)
        [ Html.p [] (LinkedText.view links "Check what you have, and you get workouts that you can do with it. The filter has the same list.")
        , choices
        ]


equipmentTitle : String
equipmentTitle =
    "Your equipment"


{-| All the themes at once, for a screen that you swipe sideways itself.
-}
viewLook : (Look -> msg) -> Look -> Html msg
viewLook onChooseLook look =
    Html.div [ Attr.class "flex flex-col gap-6" ]
        [ viewAppearances onChooseLook look
        , viewThemes (Attr.class "flex-wrap justify-center gap-6 py-1") onChooseLook look
        ]


viewAppearances : (Look -> msg) -> Look -> Html msg
viewAppearances onChooseLook look =
    viewGroup "Appearance"
        (Html.div [ Attr.class "grid grid-cols-3 gap-2" ]
            (List.map
                (\appearance -> viewAppearance { chosen = appearance == look.appearance, onPress = onChooseLook { look | appearance = appearance } } appearance)
                Look.appearances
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
        , if option.chosen then
            Html.span [ Attr.class "absolute top-1 left-1 material-count rounded-count" ] [ Icon.check ]

          else
            Html.text ""
        ]


viewThemes : Html.Attribute msg -> (Look -> msg) -> Look -> Html msg
viewThemes place onChooseLook look =
    viewGroup ("Theme · " ++ Look.themeName look.theme)
        (Html.div [ Attr.class "flex", place ]
            (List.map
                (\theme -> viewSwatch { chosen = theme == look.theme, onPress = onChooseLook { look | theme = theme } } theme)
                Look.themes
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


viewRunning : Links Route -> Actions msg -> Maybe Running -> List (Html msg)
viewRunning links actions running =
    case running of
        Nothing ->
            [ Screen.message [ Html.text "This build does not know which commit it is from." ] ]

        Just { webApp, apk, preview, otherPreviews } ->
            List.filterMap identity
                [ Maybe.map (viewPreview actions) preview
                , viewOtherPreviews actions otherPreviews
                , Just (viewBuild "Web app" (LinkedText.view links "The screens. They update by themselves, and so do the workouts.") webApp [])
                , Maybe.map viewApk apk
                ]


viewPreview : Actions msg -> Preview -> Html msg
viewPreview { onLeavePreview } preview =
    Screen.card
        [ Html.div [ Attr.class "flex items-center justify-between gap-4" ]
            [ Html.h2 [ Attr.class "text-card-title" ] [ Html.text "Preview" ]
            , if preview.canBeLeft then
                Button.close { label = "Leave the preview", onPress = onLeavePreview }

              else
                Html.text ""
            ]
        , Html.p [ Attr.class "break-words" ] [ Html.text ("You are trying “" ++ preview.name ++ "”.") ]
        , Link.external { label = "Pull request", href = Running.pullRequestUrl preview }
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
