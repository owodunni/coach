module Settings.Page exposing (Actions, view)

import Builds.Running as Running exposing (Build, Preview, Running)
import Date
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Route exposing (Route)
import UI.Button as Button
import UI.Link as Link
import UI.Screen as Screen
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)


type alias Actions msg =
    { onLeavePreview : msg
    , onOpenPreview : String -> msg
    , onForgetPreview : String -> msg
    }


view : Links Route -> Actions msg -> Maybe Running -> Html msg
view links actions running =
    Screen.view (Html.text "Settings")
        (case running of
            Nothing ->
                [ Screen.message [ Html.text "This build does not know which commit it is from." ] ]

            Just { webApp, apk, preview, otherPreviews } ->
                List.filterMap identity
                    [ Maybe.map (viewPreview actions) preview
                    , viewOtherPreviews actions otherPreviews
                    , Just (viewBuild "Web app" (LinkedText.view links "The screens and the workouts. Updates by itself.") webApp [])
                    , Maybe.map viewApk apk
                    ]
        )


viewPreview : Actions msg -> Preview -> Html msg
viewPreview { onLeavePreview } preview =
    Screen.card
        [ Html.div [ Attr.class "flex items-center justify-between gap-4" ]
            [ Html.h2 [ Attr.class "text-section font-semibold" ] [ Html.text "Preview" ]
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
                [ Html.h2 [ Attr.class "text-section font-semibold" ] [ Html.text "Opened previews" ]
                , Html.ul [ Attr.class "flex flex-col gap-2" ]
                    (List.map
                        (\name ->
                            Html.li [ Attr.class "flex items-center justify-between gap-2" ]
                                [ Html.button
                                    [ Attr.type_ "button"
                                    , Attr.class "min-h-11 min-w-0 flex-1 cursor-pointer break-words text-left font-semibold text-accent underline"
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
    Screen.card
        [ Html.h2 [ Attr.class "text-section font-semibold" ] [ Html.text title ]
        , Html.p [ Attr.class "text-ink-soft" ] explanation
        , Html.dl []
            ([ ( "Commit", viewCommit build.commit )
             , ( "Date", Html.text (Date.toIsoString build.date) )
             ]
                ++ more
                |> List.map viewRow
            )
        ]


viewRow : ( String, Html msg ) -> Html msg
viewRow ( name, value ) =
    Html.div [ Attr.class "flex min-h-11 items-center justify-between gap-4" ]
        [ Html.dt [ Attr.class "text-ink-soft" ] [ Html.text name ]
        , Html.dd [ Attr.class "min-w-0 break-words text-right" ] [ value ]
        ]


viewCommit : String -> Html msg
viewCommit commit =
    Link.external { label = String.left 7 commit, href = Running.commitUrl commit }
