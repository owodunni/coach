port module Builds.Shell exposing (acceptUpdate, closePreview, forgetPreview, notices, openPreview, running)

import Builds.Notice exposing (Apk(..), Notice(..))
import Builds.Running as Running exposing (Running, Told)


port openingPreview : (String -> msg) -> Sub msg


port previewFailed : (String -> msg) -> Sub msg


{-| The preview, or nothing when it is about a release.
-}
port needsNewApp : (Maybe String -> msg) -> Sub msg


port updateReady : (String -> msg) -> Sub msg


port waitsForRestart : (() -> msg) -> Sub msg


port runningBuilds : (Told -> msg) -> Sub msg


port acceptUpdate : () -> Cmd msg


port closePreview : () -> Cmd msg


port openPreview : String -> Cmd msg


port forgetPreview : String -> Cmd msg


notices : (Notice -> msg) -> Sub msg
notices toMsg =
    Sub.batch
        [ openingPreview (OpeningPreview >> toMsg)
        , previewFailed (PreviewFailed >> toMsg)
        , needsNewApp (Maybe.map OfPreview >> Maybe.withDefault Latest >> NeedsNewApp >> toMsg)
        , updateReady (UpdateReady >> toMsg)
        , waitsForRestart (\() -> toMsg WaitsForRestart)
        ]


running : (Running -> msg) -> Sub msg
running toMsg =
    runningBuilds (Running.from >> toMsg)
