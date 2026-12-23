module Settings.Page exposing (view)

import Builds.Running as Running exposing (Build, Running)
import Date
import Html exposing (Html)
import Html.Attributes as Attr
import UI.Link as Link
import UI.Screen as Screen


view : Maybe Running -> Html msg
view running =
    Screen.view "Settings"
        (case running of
            Nothing ->
                [ Screen.message "This build does not know which commit it is from." ]

            Just { webApp, apk } ->
                viewBuild "Web app" "The screens and the workouts. Updates by itself." webApp []
                    :: (case apk of
                            Nothing ->
                                []

                            Just build ->
                                [ viewBuild "Android app"
                                    "What you installed. It runs the web app."
                                    build
                                    [ ( "Native code from", viewCommit build.nativeCommit ) ]
                                ]
                       )
        )


viewBuild : String -> String -> Build -> List ( String, Html msg ) -> Html msg
viewBuild title explanation build more =
    Screen.card
        [ Html.h2 [ Attr.class "text-xl font-semibold" ] [ Html.text title ]
        , Html.p [ Attr.class "text-ink-soft" ] [ Html.text explanation ]
        , Html.dl []
            ([ ( "Commit", viewCommit build.commit )
             , ( "Date", Html.text (Date.toIsoString build.date) )
             ]
                ++ (build.preview |> Maybe.map (\name -> [ ( "Preview", Html.text name ) ]) |> Maybe.withDefault [])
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
