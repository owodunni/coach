module Builds.NoticeTest exposing (suite)

import Builds.Notice as Notice exposing (Apk(..))
import Expect
import Test exposing (Test)


suite : Test
suite =
    Test.test "finds the APK of a preview" <|
        \_ ->
            Notice.apkUrl (OfPreview "fix-timer")
                |> Expect.equal "https://github.com/owodunni/coach/releases/download/previews/coach-fix-timer.apk"
