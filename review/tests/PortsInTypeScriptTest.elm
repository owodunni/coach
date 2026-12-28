module PortsInTypeScriptTest exposing (suite)

import Dict
import PortsInTypeScript exposing (rule)
import Review.Project as Project
import Review.Test
import Review.Test.Dependencies
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "PortsInTypeScript"
        [ test "writes the types of the ports and the flags, with what aliases stand for" <|
            \_ ->
                run "// Old"
                    |> Review.Test.expectErrorsForExtraFile "src/ports.d.ts"
                        [ Review.Test.error
                            { message = "This is not what the ports in Elm say"
                            , details = [ "Accept the fix of `pnpm exec elm-review --fix`. TypeScript then reports what has to change on its side." ]
                            , under = "//"
                            }
                            |> Review.Test.whenFixed typeScript
                        ]
        , test "accepts the same types with other whitespace" <|
            \_ ->
                run (String.replace "readonly string[]" "\n      readonly string[]\n    " typeScript)
                    |> Review.Test.expectNoErrors
        ]


run : String -> Review.Test.ReviewResult
run content =
    [ "port module A exposing (heard, play)\n\nimport Tone exposing (Tone)\n\nport play : Maybe Tone -> Cmd msg\n\nport move : ( Int, Array String ) -> Cmd msg\n\nport fold : Set Int -> Cmd msg\n\nport heard : (List String -> msg) -> Sub msg\n"
    , "module Tone exposing (Tone, main)\n\ntype alias Tone =\n    { hertz : Int, isLast : Bool }\n\nmain : Program () () ()\nmain =\n    app\n"
    ]
        |> Review.Test.runOnModulesWithProjectData
            (Project.addExtraFiles (Dict.singleton "src/ports.d.ts" content) Review.Test.Dependencies.projectWithElmCore)
            rule


typeScript : String
typeScript =
    """// Written by `review/src/PortsInTypeScript.elm`.
declare module "*.elm" {
  export interface ElmPorts {
    readonly fold: FromElm<NotKnownTo_PortsInTypeScript>;
    readonly heard: ToElm<readonly string[]>;
    readonly move: FromElm<readonly [number, readonly string[]]>;
    readonly play: FromElm<{
      readonly hertz: number;
      readonly isLast: boolean;
    } | null>;
  }

  export interface ElmFlags {
    readonly Tone: null;
  }
}
"""
