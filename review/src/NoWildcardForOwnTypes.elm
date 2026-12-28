module NoWildcardForOwnTypes exposing (rule)

import Dict exposing (Dict)
import Elm.Syntax.Declaration as Declaration exposing (Declaration)
import Elm.Syntax.Expression as Expression exposing (Expression)
import Elm.Syntax.ModuleName exposing (ModuleName)
import Elm.Syntax.Node as Node exposing (Node)
import Elm.Syntax.Pattern as Pattern exposing (Pattern)
import Review.ModuleNameLookupTable as ModuleNameLookupTable exposing (ModuleNameLookupTable)
import Review.Rule as Rule exposing (Rule)
import Set exposing (Set)


{-| A `_ ->` hides a variant that you add later from the compiler. In the variants of our own types, every one has to be named, also
inside a `Just`. A name for the rest is fine, as you do something
with it. With pairs there would be too many.
-}
rule : Rule
rule =
    Rule.newProjectRuleSchema "NoWildcardForOwnTypes" Dict.empty
        |> Rule.withModuleVisitor
            (Rule.withDeclarationListVisitor (\declarations context -> ( [], { context | variants = Dict.insert [] (variantsIn declarations) context.variants } ))
                >> Rule.withExpressionEnterVisitor (\expression context -> ( check context expression, context ))
            )
        |> Rule.withModuleContextUsingContextCreator
            { fromProjectToModule = Rule.initContextCreator (\lookupTable variants -> { lookupTable = lookupTable, variants = variants }) |> Rule.withModuleNameLookupTable
            , fromModuleToProject = Rule.initContextCreator (\moduleName { variants } -> Dict.singleton moduleName (Dict.get [] variants |> Maybe.withDefault Set.empty)) |> Rule.withModuleName
            , foldProjectContexts = Dict.union
            }
        |> Rule.withContextFromImportedModules
        |> Rule.fromProjectRuleSchema


{-| The variants of the types in each module. That without a name is the one we are in.
-}
type alias Context =
    { lookupTable : ModuleNameLookupTable, variants : Dict ModuleName (Set String) }


variantsIn : List (Node Declaration) -> Set String
variantsIn =
    List.concatMap
        (\declaration ->
            case Node.value declaration of
                Declaration.CustomTypeDeclaration { constructors } ->
                    List.map (Node.value >> .name >> Node.value) constructors

                _ ->
                    []
        )
        >> Set.fromList


check : Context -> Node Expression -> List (Rule.Error {})
check context expression =
    case Node.value expression of
        Expression.CaseExpression { cases } ->
            let
                patterns : List (Node Pattern)
                patterns =
                    List.map Tuple.first cases
            in
            if List.any (isOwnVariant context) patterns then
                List.concatMap wildcards patterns |> List.map toError

            else
                []

        _ ->
            []


isOwnVariant : Context -> Node Pattern -> Bool
isOwnVariant context pattern =
    case Node.value pattern of
        Pattern.NamedPattern { name } arguments ->
            (ModuleNameLookupTable.moduleNameFor context.lookupTable pattern
                |> Maybe.andThen (\moduleName -> Dict.get moduleName context.variants)
                |> Maybe.map (Set.member name)
                |> Maybe.withDefault False
            )
                || (name == "Just" && List.any (isOwnVariant context) arguments)

        Pattern.ParenthesizedPattern inner ->
            isOwnVariant context inner

        Pattern.AsPattern inner _ ->
            isOwnVariant context inner

        _ ->
            False


wildcards : Node Pattern -> List (Node Pattern)
wildcards pattern =
    case Node.value pattern of
        Pattern.AllPattern ->
            [ pattern ]

        Pattern.NamedPattern { name } [ inner ] ->
            if name == "Just" then
                wildcards inner

            else
                []

        Pattern.ParenthesizedPattern inner ->
            wildcards inner

        _ ->
            []


toError : Node Pattern -> Rule.Error {}
toError pattern =
    Rule.error
        { message = "This hides the variants that are not named"
        , details = [ "Name every one of them, so that the compiler asks what to do with a new one." ]
        }
        (Node.range pattern)
