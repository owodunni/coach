module Builds.RunningTest exposing (suite)

import Builds.Running as Running
import Date
import Expect
import Json.Decode as Decode
import Test exposing (Test)
import Time


suite : Test
suite =
    Test.describe "Builds.Running"
        [ Test.test "reads the web app and the APK it runs in" <|
            \_ ->
                """
                { "webApp": { "commit": "aaa", "builtAt": 1798000000, "nativeCommit": "bbb", "preview": "fix-timer" }
                , "apk": { "commit": "bbb", "builtAt": 0, "nativeCommit": "bbb", "preview": null }
                }
                """
                    |> Decode.decodeString Running.decoder
                    |> Expect.equal
                        (Ok
                            { webApp = { commit = "aaa", date = Date.fromCalendarDate 2026 Time.Dec 23, nativeCommit = "bbb", preview = Just "fix-timer" }
                            , apk = Just { commit = "bbb", date = Date.fromCalendarDate 1970 Time.Jan 1, nativeCommit = "bbb", preview = Nothing }
                            }
                        )
        ]
