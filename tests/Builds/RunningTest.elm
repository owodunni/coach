module Builds.RunningTest exposing (suite)

import Builds.Running as Running
import Date
import Expect
import Test exposing (Test)
import Time


suite : Test
suite =
    Test.describe "Builds.Running"
        [ Test.test "reads when the web app and its APK were built" <|
            \_ ->
                Running.from
                    { webApp = { commit = "aaa", builtAt = 1798000000, nativeCommit = "bbb" }
                    , apk = Just { commit = "bbb", builtAt = 0, nativeCommit = "bbb" }
                    , preview = Nothing
                    , otherPreviews = []
                    }
                    |> Expect.equal
                        { webApp = { commit = "aaa", date = Date.fromCalendarDate 2026 Time.Dec 23, nativeCommit = "bbb" }
                        , apk = Just { commit = "bbb", date = Date.fromCalendarDate 1970 Time.Jan 1, nativeCommit = "bbb" }
                        , preview = Nothing
                        , otherPreviews = []
                        }
        , Test.test "finds the pull request of a branch" <|
            \_ ->
                Running.pullRequestUrl { name = "fix-timer", branch = "fix/timer", canBeLeft = True }
                    |> Expect.equal "https://github.com/owodunni/coach/pull/fix%2Ftimer"
        ]
