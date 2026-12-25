module NoDuplicateUtilitiesTest exposing (suite)

import NoDuplicateUtilities exposing (rule)
import Review.Project as Project
import Review.Test
import Review.Test.Dependencies
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "NoDuplicateUtilities"
        [ test "reports the second of two that do the same" <|
            \_ ->
                run "" "@utility segments {\n  display: flex;\n\n  &:empty {\n    gap: 0;\n  }\n}\n\n@utility chips {\n  /* Another word for it. */\n  display: flex;\n\n  &:empty {\n    gap: 0;\n  }\n}\n"
                    |> Review.Test.expectErrorsForExtraFile "src/style.css"
                        [ Review.Test.error
                            { message = "`chips` does the same as `segments`"
                            , details = [ "Use `segments` in both places, and give it a name that fits both." ]
                            , under = "@utility chips"
                            }
                        ]
        , test "allows two that start the same" <|
            \_ ->
                run "" "@utility segments {\n  &:empty {\n    gap: 0;\n  }\n}\n\n@utility chips {\n  &:empty {\n    gap: 0;\n  }\n\n  display: flex;\n}\n"
                    |> Review.Test.expectNoErrors
        , test "allows two that a platform tells apart" <|
            \_ ->
                run ".toolbar {\n  gap: 0;\n}\n\n.tab-bar {\n  gap: 1rem;\n}\n" hooks
                    |> Review.Test.expectNoErrors
        , test "reports one that the platform leaves alone" <|
            \_ ->
                run ".toolbar {\n  gap: 0;\n}\n" hooks
                    |> Review.Test.expectErrorsForExtraFile "src/style.css"
                        [ Review.Test.error
                            { message = "`tab-bar` does the same as `toolbar`"
                            , details = [ "Use `toolbar` in both places, and give it a name that fits both." ]
                            , under = "@utility tab-bar"
                            }
                        ]
        ]


hooks : String
hooks =
    "@utility toolbar {\n  display: flex;\n}\n\n@utility tab-bar {\n  display: flex;\n}\n"


run : String -> String -> Review.Test.ReviewResult
run platform css =
    Review.Test.runWithProjectData
        (Review.Test.Dependencies.projectWithElmCore
            |> Project.addExtraFile { path = "src/style.css", source = css }
            |> Project.addExtraFile { path = "src/ios.css", source = platform }
        )
        rule
        "module A exposing (a)\na = 1\n"
