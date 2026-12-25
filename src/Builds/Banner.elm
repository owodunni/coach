module Builds.Banner exposing (view)

import Builds.Notice as Notice exposing (Apk(..), Notice(..))
import Html exposing (Html)
import Html.Attributes as Attr
import UI.Button as Button


view : { onClose : msg, onUpdate : msg } -> Maybe Notice -> Html msg
view { onClose, onUpdate } notice =
    -- Always there, because screen readers only announce changes inside it.
    Html.div [ Attr.attribute "aria-live" "polite" ]
        (case notice of
            Nothing ->
                []

            Just (OpeningPreview name) ->
                [ viewNotice ("Opening the preview of " ++ quoted name ++ "…") [] ]

            Just (PreviewFailed name) ->
                [ viewNotice ("Could not open the preview of " ++ quoted name ++ ". Check your network, and that its build is done.")
                    [ Button.secondary { label = "Close", onPress = onClose } ]
                ]

            Just (NeedsNewApp apk) ->
                [ viewNotice
                    (case apk of
                        Latest ->
                            "There is a new version of Coach to install."

                        OfPreview name ->
                            "The newest build of " ++ quoted name ++ " needs its own app. It installs as “coach debug”, beside Coach."
                    )
                    [ Button.externalLink { label = "Download it", href = Notice.apkUrl apk }
                    , Button.secondary { label = "Not now", onPress = onClose }
                    ]
                ]

            Just (UpdateReady name) ->
                [ viewNotice ("There is a newer build of " ++ quoted name ++ ".")
                    [ Button.secondary { label = "Update now", onPress = onUpdate }
                    , Button.secondary { label = "Not now", onPress = onClose }
                    ]
                ]

            Just WaitsForRestart ->
                [ viewNotice "A new version of Coach is ready."
                    [ Button.secondary { label = "Restart now", onPress = onUpdate }
                    , Button.secondary { label = "Not now", onPress = onClose }
                    ]
                ]
        )


viewNotice : String -> List (Html msg) -> Html msg
viewNotice message actions =
    Html.div [ Attr.class "flex flex-col gap-2 material-floating rounded-floating p-3" ]
        [ Html.p [] [ Html.text message ]
        , Html.div [ Attr.class "flex flex-wrap gap-2" ] actions
        ]


quoted : String -> String
quoted name =
    "“" ++ name ++ "”"
