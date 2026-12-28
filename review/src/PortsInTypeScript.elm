module PortsInTypeScript exposing (rule)

import Dict exposing (Dict)
import Elm.Syntax.Declaration as Declaration exposing (Declaration)
import Elm.Syntax.ModuleName exposing (ModuleName)
import Elm.Syntax.Node as Node exposing (Node)
import Elm.Syntax.Signature exposing (Signature)
import Elm.Syntax.TypeAnnotation as TypeAnnotation exposing (TypeAnnotation)
import Review.FilePattern as FilePattern
import Review.Fix as Fix
import Review.ModuleNameLookupTable as ModuleNameLookupTable exposing (ModuleNameLookupTable)
import Review.Rule as Rule exposing (Rule)


{-| Elm checks its side of a port and TypeScript its own, but nothing checks one against the other. This writes the types of the
ports, and of what a program starts with, for TypeScript.
-}
rule : Rule
rule =
    Rule.newProjectRuleSchema "PortsInTypeScript" { ports = [], flags = [], aliases = Dict.empty, file = Nothing }
        |> Rule.withExtraFilesProjectVisitor (\files context -> ( [], { context | file = Dict.get path files } )) [ FilePattern.include path ]
        |> Rule.withModuleVisitor (Rule.withDeclarationEnterVisitor (\declaration context -> ( [], visit (Node.value declaration) context )))
        |> Rule.withModuleContextUsingContextCreator
            { fromProjectToModule =
                Rule.initContextCreator (\lookupTable moduleName _ -> { lookupTable = lookupTable, moduleName = moduleName, ports = [], flags = [], aliases = Dict.empty })
                    |> Rule.withModuleNameLookupTable
                    |> Rule.withModuleName
            , fromModuleToProject = Rule.initContextCreator (\{ ports, flags, aliases } -> { ports = ports, flags = flags, aliases = aliases, file = Nothing })
            , foldProjectContexts =
                \one other ->
                    { ports = one.ports ++ other.ports
                    , flags = one.flags ++ other.flags
                    , aliases = Dict.union one.aliases other.aliases
                    , file = other.file
                    }
            }
        |> Rule.withFinalProjectEvaluation check
        |> Rule.fromProjectRuleSchema


path : String
path =
    "src/ports.d.ts"


type alias ProjectContext =
    Found { file : Maybe { fileKey : Rule.ExtraFileKey, content : String } }


type alias ModuleContext =
    Found { lookupTable : ModuleNameLookupTable, moduleName : ModuleName }


type alias Found context =
    { context
        | ports : List ( String, Port )
        , flags : List ( String, Shape )
        , aliases : Dict ( ModuleName, String ) Shape
    }


type Port
    = ToElm Shape
    | FromElm Shape


type Shape
    = Nothing_
    | Named ( ModuleName, String ) (List Shape)
    | Record (List ( String, Shape ))
    | Tuple (List Shape)
    | Unsupported


visit : Declaration -> ModuleContext -> ModuleContext
visit declaration context =
    case declaration of
        Declaration.PortDeclaration signature ->
            case portOf context signature of
                Just found ->
                    { context | ports = ( Node.value signature.name, found ) :: context.ports }

                Nothing ->
                    context

        Declaration.AliasDeclaration { name, typeAnnotation } ->
            { context | aliases = Dict.insert ( context.moduleName, Node.value name ) (toShape context typeAnnotation) context.aliases }

        Declaration.FunctionDeclaration { signature } ->
            case Maybe.map (Node.value >> .typeAnnotation >> Node.value) signature of
                Just (TypeAnnotation.Typed name (flags :: _)) ->
                    if Node.value name == ( [], "Program" ) then
                        { context | flags = ( String.concat context.moduleName, toShape context flags ) :: context.flags }

                    else
                        context

                _ ->
                    context

        _ ->
            context


portOf : ModuleContext -> Signature -> Maybe Port
portOf context { typeAnnotation } =
    case Node.value typeAnnotation of
        TypeAnnotation.FunctionTypeAnnotation argument _ ->
            case Node.value argument of
                TypeAnnotation.FunctionTypeAnnotation received _ ->
                    Just (ToElm (toShape context received))

                _ ->
                    Just (FromElm (toShape context argument))

        _ ->
            Nothing


toShape : ModuleContext -> Node TypeAnnotation -> Shape
toShape context annotation =
    case Node.value annotation of
        TypeAnnotation.Unit ->
            Nothing_

        TypeAnnotation.Typed name arguments ->
            Named
                ( case ModuleNameLookupTable.moduleNameFor context.lookupTable name of
                    Just [] ->
                        context.moduleName

                    Just moduleName ->
                        moduleName

                    Nothing ->
                        []
                , Tuple.second (Node.value name)
                )
                (List.map (toShape context) arguments)

        TypeAnnotation.Record fields ->
            Record (List.map (Node.value >> Tuple.mapBoth Node.value (toShape context)) fields)

        TypeAnnotation.Tupled parts ->
            Tuple (List.map (toShape context) parts)

        _ ->
            Unsupported


check : ProjectContext -> List (Rule.Error scope)
check { ports, flags, aliases, file } =
    let
        expected : String
        expected =
            typeScript
                [ ( "ElmPorts", List.map (Tuple.mapSecond (viewPort aliases)) ports )
                , ( "ElmFlags", List.map (Tuple.mapSecond (viewShape aliases 2)) flags )
                ]
    in
    case file of
        Just { fileKey, content } ->
            if withoutWhitespace content == withoutWhitespace expected then
                []

            else
                let
                    all : { start : { row : Int, column : Int }, end : { row : Int, column : Int } }
                    all =
                        { start = { row = 1, column = 1 }, end = { row = List.length (String.lines content) + 1, column = 1 } }
                in
                [ Rule.errorForExtraFileWithFix fileKey
                    { message = "This is not what the ports in Elm say"
                    , details = [ "Accept the fix of `pnpm exec elm-review --fix`. TypeScript then reports what has to change on its side." ]
                    }
                    { start = { row = 1, column = 1 }, end = { row = 1, column = 3 } }
                    [ Fix.replaceRangeBy all expected ]
                ]

        Nothing ->
            [ Rule.globalError
                { message = "There is no " ++ path
                , details = [ "Make an empty one, and accept the fix of `pnpm exec elm-review --fix`." ]
                }
            ]


{-| Prettier lays the file out.
-}
withoutWhitespace : String -> String
withoutWhitespace =
    String.words >> String.concat


typeScript : List ( String, List ( String, String ) ) -> String
typeScript interfaces =
    "// Written by `review/src/PortsInTypeScript.elm`.\ndeclare module \"*.elm\" {\n"
        ++ (interfaces
                |> List.map (\( name, fields ) -> "  export interface " ++ name ++ " {\n" ++ String.concat (List.sort fields |> List.map (viewField 2)) ++ "  }\n")
                |> String.join "\n"
           )
        ++ "}\n"


viewField : Int -> ( String, String ) -> String
viewField depth ( name, value ) =
    String.repeat depth "  " ++ "readonly " ++ name ++ ": " ++ value ++ ";\n"


viewPort : Dict ( ModuleName, String ) Shape -> Port -> String
viewPort aliases found =
    case found of
        ToElm shape ->
            "ToElm<" ++ viewShape aliases 2 shape ++ ">"

        FromElm shape ->
            "FromElm<" ++ viewShape aliases 2 shape ++ ">"


viewShape : Dict ( ModuleName, String ) Shape -> Int -> Shape -> String
viewShape aliases depth shape =
    case shape of
        Nothing_ ->
            "null"

        Record fields ->
            "{\n" ++ String.concat (List.map (Tuple.mapSecond (viewShape aliases (depth + 1)) >> viewField (depth + 1)) fields) ++ String.repeat depth "  " ++ "}"

        Tuple parts ->
            "readonly [" ++ String.join ", " (List.map (viewShape aliases depth) parts) ++ "]"

        Named ( _, "List" ) [ item ] ->
            viewList aliases depth item

        Named ( _, "Array" ) [ item ] ->
            viewList aliases depth item

        Named ( _, "Maybe" ) [ item ] ->
            viewShape aliases depth item ++ " | null"

        Named ( moduleName, name ) _ ->
            case Dict.get ( moduleName, name ) aliases of
                Just alias ->
                    viewShape aliases depth alias

                Nothing ->
                    Dict.get name primitives |> Maybe.withDefault unknown

        Unsupported ->
            unknown


viewList : Dict ( ModuleName, String ) Shape -> Int -> Shape -> String
viewList aliases depth item =
    "readonly " ++ inBrackets (viewShape aliases depth item) ++ "[]"


{-| No type has this name, so TypeScript reports it. It would accept anything for a `never` from Elm.
-}
unknown : String
unknown =
    "NotKnownTo_PortsInTypeScript"


{-| Only what is a union or a list needs them.
-}
inBrackets : String -> String
inBrackets item =
    if String.endsWith "| null" item || String.startsWith "readonly" item then
        "(" ++ item ++ ")"

    else
        item


{-| `Value` is any JSON, which TypeScript has to describe itself.
-}
primitives : Dict String String
primitives =
    Dict.fromList [ ( "String", "string" ), ( "Int", "number" ), ( "Float", "number" ), ( "Bool", "boolean" ), ( "Value", "unknown" ) ]
