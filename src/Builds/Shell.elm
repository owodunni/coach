port module Builds.Shell exposing (forget, leavePreview, notices, open, running, updateNow)

import Builds.Notice as Notice exposing (Notice)
import Builds.Running as Running exposing (Running)
import Json.Decode as Decode


port buildNotices : (Decode.Value -> msg) -> Sub msg


port runningBuilds : (Decode.Value -> msg) -> Sub msg


port acceptUpdate : () -> Cmd msg


port closePreview : () -> Cmd msg


port openPreview : String -> Cmd msg


port forgetPreview : String -> Cmd msg


notices : (Maybe Notice -> msg) -> Sub msg
notices toMsg =
    buildNotices (Decode.decodeValue Notice.decoder >> Result.toMaybe >> toMsg)


running : (Maybe Running -> msg) -> Sub msg
running toMsg =
    runningBuilds (Decode.decodeValue Running.decoder >> Result.toMaybe >> toMsg)


leavePreview : Cmd msg
leavePreview =
    closePreview ()


open : String -> Cmd msg
open =
    openPreview


forget : String -> Cmd msg
forget =
    forgetPreview


updateNow : Cmd msg
updateNow =
    acceptUpdate ()
