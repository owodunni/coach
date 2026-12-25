module OnlyDesignSystemSelectorsTest exposing (suite)

import OnlyDesignSystemSelectors exposing (rule)
import Review.Project as Project
import Review.Test
import Review.Test.Dependencies
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "OnlyDesignSystemSelectors"
        [ describe "allows"
            (List.map (\selector -> test selector <| \_ -> platformWith selector |> Review.Test.expectNoErrors)
                [ ":root[data-platform=\"ios\"]"
                , ".toolbar::before"
                , ".material-bar > :not(:last-child)"
                , "body"
                , ":is(a, button):active"
                , "[aria-current=\"page\"] [data-icon=\".px-4\"]"
                , "@media (prefers-reduced-motion: reduce)"
                , "/* .px-4 { */ .toolbar"
                , ".toolbar:nth-child(odd)"
                , "::view-transition-old(root)"
                , "12.5%"
                , "/* 🔥 */ .toolbar"
                ]
            )
        , describe "reports"
            (List.map reports
                [ ( ".px-4.toolbar", ".px-4" )
                , ( ".bg-accent .toolbar", ".bg-accent" )
                , ( ".toolbar:not(.unknown)", ".unknown" )
                , ( "@media (width > 40rem) { .px-4", ".px-4" )
                , ( "#screen", "#screen" )
                , ( "main", "main" )
                , ( "[type=\"search\"]", "[type=\"search\"]" )
                ]
            )
        , test "leaves src/style.css alone" <|
            \_ ->
                run [ { path = "src/style.css", source = "main {\n  color: red;\n}\n" } ]
                    |> Review.Test.expectNoErrors
        ]


reports : ( String, String ) -> Test
reports ( selector, reported ) =
    test selector <|
        \_ ->
            platformWith selector
                |> Review.Test.expectErrorsForExtraFile "src/ios.css"
                    [ Review.Test.error
                        { message = "`" ++ reported ++ "` is not there for a platform to change"
                        , details =
                            [ "Give a role or a material another value. If that is not enough, add an `@utility` to src/style.css, named after what it is for, and use it in the view and here."
                            , "docs/design.md explains how a platform changes the design system."
                            ]
                        , under = reported
                        }
                    ]


platformWith : String -> Review.Test.ReviewResult
platformWith selector =
    run
        [ { path = "src/style.css"
          , source = "@theme {\n  --color-accent: red;\n}\n\n@utility toolbar {\n  height: 0;\n}\n\n@utility material-bar {\n  border: none;\n}\n"
          }
        , { path = "src/ios.css", source = "/* It's nested. */\n.toolbar {\n  background: url(\"a{b;c/*\");\n\n  " ++ selector ++ " {\n    color: red;\n  }\n}\n" }
        ]


run : List { path : String, source : String } -> Review.Test.ReviewResult
run files =
    Review.Test.runWithProjectData
        (List.foldl Project.addExtraFile Review.Test.Dependencies.projectWithElmCore files)
        rule
        "module A exposing (a)\na = 1\n"
