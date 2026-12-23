module OnlyDesignSystemClassesTest exposing (suite)

import Expect
import OnlyDesignSystemClasses exposing (rule)
import Review.Project as Project exposing (Project)
import Review.Test
import Review.Test.Dependencies
import Test exposing (Test, describe, test)
import Test.Runner


suite : Test
suite =
    describe "OnlyDesignSystemClasses"
        [ describe "allows"
            (List.map allows
                [ "rounded-button rounded-t-button"
                , "bg-accent text-accent"
                , "text-title text-center"
                , "min-h-control min-h-11 -mt-2.5 w-1/2"
                , "max-w-page font-strong opacity-disabled icon-close"
                , "material-card"
                , "flex flex-col items-center gap-4"
                , "disabled:opacity-disabled landscape:flex-row"
                ]
            )
        , describe "reports"
            (List.map reports
                [ "rounded-lg"
                , "rounded"
                , "rounded-full"
                , "rounded-[7px]"
                , "bg-red-500"
                , "bg-[#ff0000]"
                , "bg-accent/50"
                , "bg-palette-green-600"
                , "text-sm"
                , "font-bold"
                , "border"
                , "border-2"
                , "shadow-lg"
                , "opacity-50"
                , "backdrop-blur-md"
                , "underline"
                , "transition"
                , "dark:bg-accent"
                , "landscape:rounded-lg"
                , "icon-unknown"
                , "material-unknown"
                , "flexx"
                ]
            )
        , test "suggests the roles there are" <|
            \_ ->
                errorsOf "Attr.class \"rounded-lg\""
                    |> Review.Test.expectErrorsForModules
                        [ ( "A"
                          , [ Review.Test.error
                                { message = "`rounded-lg` is not in the design system"
                                , details =
                                    [ "Use one of these, or add a role to src/style.css: rounded-b-button, rounded-bl-button, rounded-br-button, rounded-button, rounded-l-button, rounded-r-button, rounded-t-button, rounded-tl-button, rounded-tr-button."
                                    , "docs/design.md explains the design system. If the class only places things, and has nothing to do with looks, add it to review/src/DesignSystem.elm."
                                    ]
                                , under = "\"rounded-lg\""
                                }
                            ]
                          )
                        ]
        , describe "checks every branch"
            (List.map (finds "`shadow-lg` is not in the design system")
                [ "Attr.class (if yes then \"flex\" else \"shadow-lg\")"
                , "Attr.class (case yes of\n        True -> \"shadow-lg\"\n        False -> \"flex\")"
                ]
            )
        , describe "reports what it cannot check"
            (List.map (finds "Write the classes out")
                [ "Attr.class name"
                , "Attr.class (\"rounded-\" ++ name)"
                , "Attr.class <| \"flex\""
                , "List.map Attr.class names"
                , "Attr.classList [ ( \"flex\", yes ) ]"
                ]
            )
        , describe "reports ways around it"
            (List.map (finds "goes around the design system")
                [ "Attr.style \"border-radius\" \"7px\""
                , "Svg.fill \"#ff0000\""
                , "Svg.stroke \"red\""
                , "Attr.attribute \"class\" \"rounded-lg\""
                , "Attr.attribute \"style\" \"color: red\""
                , "Attr.property \"className\" name"
                ]
            )
        , test "allows a drawing in the colour of the text" <|
            \_ ->
                errorsOf "[ Svg.fill \"none\", Svg.stroke \"currentColor\", Svg.class \"flex\" ]" |> Review.Test.expectNoErrors
        , finds "is not in the design system" "Svg.class \"rounded-lg\""
        , test "allows the styles that only a value can give" <|
            \_ ->
                errorsOf "Attr.style \"flex-grow\" size" |> Review.Test.expectNoErrors
        ]


allows : String -> Test
allows classes =
    test classes <|
        \_ ->
            errorsOf ("Attr.class \"" ++ classes ++ "\"") |> Review.Test.expectNoErrors


reports : String -> Test
reports class =
    finds "is not in the design system" ("Attr.class \"" ++ class ++ "\"")


finds : String -> String -> Test
finds message expression =
    test expression <|
        \_ ->
            case errorsOf expression |> Review.Test.expectNoErrors |> Test.Runner.getFailureReason of
                Just { description } ->
                    if String.contains message description then
                        Expect.pass

                    else
                        Expect.fail description

                Nothing ->
                    Expect.fail "Expected an error"


errorsOf : String -> Review.Test.ReviewResult
errorsOf expression =
    "module A exposing (a)\nimport Html.Attributes as Attr\nimport Svg.Attributes as Svg\na =\n    "
        ++ expression
        |> Review.Test.runWithProjectData project rule


project : Project
project =
    Review.Test.Dependencies.projectWithElmCore
        |> Project.addExtraFile
            { path = "src/style.css"
            , source = """
@theme {
  --radius-*: initial;
  --palette-green-600: #1f6b4a;
  --color-accent: var(--palette-green-600);
  --radius-button: 0.5rem;
  --text-title: 1.875rem;
  --text-title--line-height: 1.2;
  --font-weight-strong: 600;
  --spacing-control: 3rem;
  --container-page: 28rem;
  --opacity-disabled: 0.5;
  --icon-close: "x";
}

@utility material-card {
  border: none;
}
"""
            }
