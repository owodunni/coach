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
        [ Test.fuzz (Fuzz.intRange 1 9999) "reads what is told about a pull request" <|
            \number ->
                [ "openingPreview", "showingPreview", "previewFailed", "needsNewApp", "updateReady" ]
                    |> List.map (\kind -> decode kind (Encode.int number))
                    |> Expect.equal
                        [ Just (OpeningPreview number)
                        , Just (ShowingPreview number)
                        , Just (PreviewFailed number)
                        , Just (NeedsNewApp (OfPullRequest number))
                        , Just (UpdateReady number)
                        ]
        , Test.test "reads that a release needs a new app" <|
            \_ ->
                decode "needsNewApp" Encode.null
                    |> Expect.equal (Just (NeedsNewApp Latest))
        , Test.test "ignores a preview without a pull request" <|
            \_ ->
                decode "showingPreview" Encode.null
                    |> Expect.equal Nothing
        , Test.test "finds the APK of a pull request" <|
            \_ ->
                Notice.apkUrl (OfPullRequest 12)
                    |> Expect.equal "https://github.com/owodunni/coach/releases/download/previews/coach-pr-12.apk"
        ]


decode : String -> Encode.Value -> Maybe Notice
decode kind preview =
    Encode.object [ ( "kind", Encode.string kind ), ( "preview", preview ) ]
        |> Decode.decodeValue Notice.decoder
        |> Result.toMaybe
