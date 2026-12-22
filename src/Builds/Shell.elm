port module Builds.Shell exposing (leavePreview, notices, updateNow)

import Builds.Notice as Notice exposing (Notice)
import Json.Decode as Decode


port buildNotices : (Decode.Value -> msg) -> Sub msg


port acceptUpdate : () -> Cmd msg


port closePreview : () -> Cmd msg


notices : (Maybe Notice -> msg) -> Sub msg
notices toMsg =
    buildNotices (Decode.decodeValue Notice.decoder >> Result.toMaybe >> toMsg)


leavePreview : Cmd msg
leavePreview =
    closePreview ()


updateNow : Cmd msg
updateNow =
    acceptUpdate ()
