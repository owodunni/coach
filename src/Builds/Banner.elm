module Builds.Banner exposing (view)

import Builds.Notice as Notice exposing (Apk(..), Notice(..))
import Html exposing (Html)
import Html.Attributes as Attr
import UI.Button as Button


view : { onClose : msg, onLeavePreview : msg, onUpdate : msg } -> Maybe Notice -> Html msg
view { onClose, onLeavePreview, onUpdate } notice =
    -- Always there, because screen readers only announce changes inside it.
    Html.div [ Attr.attribute "aria-live" "polite" ]
        (case notice of
            Nothing ->
                []

            Just (OpeningPreview number) ->
                [ viewNotice ("Opening the preview of " ++ pullRequest number ++ "…") [] ]

            Just (ShowingPreview number) ->
                [ viewNotice ("Preview of " ++ pullRequest number)
                    [ Button.secondary { label = "Leave the preview", onPress = onLeavePreview } ]
                ]

            Just (PreviewFailed number) ->
                [ viewNotice ("Could not open the preview of " ++ pullRequest number ++ ". Check your network, and that its build is done.")
                    [ Button.secondary { label = "Close", onPress = onClose } ]
                ]

            Just (NeedsNewApp apk) ->
                [ viewNotice
                    (case apk of
                        Latest ->
                            "There is a new version of Coach to install."

                        OfPullRequest number ->
                            "The newest build of " ++ pullRequest number ++ " needs its own app. It installs as “coach debug”, beside Coach."
                    )
                    [ Button.externalLink { label = "Download it", href = Notice.apkUrl apk }
                    , Button.secondary { label = "Not now", onPress = onClose }
                    ]
                ]

            Just (UpdateReady number) ->
                [ viewNotice ("There is a newer build of " ++ pullRequest number ++ ".")
                    [ Button.secondary { label = "Update now", onPress = onUpdate }
                    , Button.secondary { label = "Not now", onPress = onClose }
                    ]
                ]
        )


viewNotice : String -> List (Html msg) -> Html msg
viewNotice message actions =
    Html.div [ Attr.class "flex flex-col gap-2 border-t border-line bg-card p-3" ]
        [ Html.p [] [ Html.text message ]
        , Html.div [ Attr.class "flex flex-wrap gap-2" ] actions
        ]


pullRequest : Int -> String
pullRequest number =
    "pull request " ++ String.fromInt number
