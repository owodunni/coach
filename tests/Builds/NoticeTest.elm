module Builds.NoticeTest exposing (suite)

import Builds.Notice as Notice exposing (Apk(..), Notice(..))
import Expect
import Fuzz
import Json.Decode as Decode
import Json.Encode as Encode
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Builds.Notice"
        [ Test.fuzz Fuzz.string "reads what is told about a preview" <|
            \name ->
                [ "openingPreview", "previewFailed", "needsNewApp", "updateReady" ]
                    |> List.map (\kind -> decode kind (Encode.string name))
                    |> Expect.equal
                        [ Just (OpeningPreview name)
                        , Just (PreviewFailed name)
                        , Just (NeedsNewApp (OfPreview name))
                        , Just (UpdateReady name)
                        ]
        , Test.test "reads that a release needs a new app" <|
            \_ ->
                decode "needsNewApp" Encode.null
                    |> Expect.equal (Just (NeedsNewApp Latest))
        , Test.test "reads that a new version waits for a restart" <|
            \_ ->
                decode "waitsForRestart" Encode.null
                    |> Expect.equal (Just WaitsForRestart)
        , Test.test "ignores a preview without a name" <|
            \_ ->
                decode "updateReady" Encode.null
                    |> Expect.equal Nothing
        , Test.test "finds the APK of a preview" <|
            \_ ->
                Notice.apkUrl (OfPreview "fix-timer")
                    |> Expect.equal "https://github.com/owodunni/coach/releases/download/previews/coach-fix-timer.apk"
        ]


decode : String -> Encode.Value -> Maybe Notice
decode kind preview =
    Encode.object [ ( "kind", Encode.string kind ), ( "preview", preview ) ]
        |> Decode.decodeValue Notice.decoder
        |> Result.toMaybe
