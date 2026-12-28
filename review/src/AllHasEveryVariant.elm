module AllHasEveryVariant exposing (rule)

import Dict exposing (Dict)
import Elm.Syntax.Declaration as Declaration exposing (Declaration)
import Elm.Syntax.Expression as Expression exposing (Expression, Function)
import Elm.Syntax.ModuleName exposing (ModuleName)
import Elm.Syntax.Node as Node exposing (Node)
import Elm.Syntax.TypeAnnotation as TypeAnnotation exposing (TypeAnnotation)
import Review.ModuleNameLookupTable as ModuleNameLookupTable exposing (ModuleNameLookupTable)
import Review.Rule as Rule exposing (Rule)
import Set exposing (Set)


{-| A list with a name that starts with `all` has to name every variant of its type, however it is put together. What a variant
holds gets a list of its own, such as `List.map Main allMainKinds`.
-}
rule : Rule
rule =
    Rule.newProjectRuleSchema "AllHasEveryVariant" Dict.empty
        |> Rule.withModuleVisitor
            (Rule.withDeclarationListVisitor (\declarations context -> ( [], { context | types = Dict.union (typesIn context.moduleName declarations) context.types } ))
                >> Rule.withDeclarationEnterVisitor (\declaration context -> ( check context (Node.value declaration), context ))
            )
        |> Rule.withModuleContextUsingContextCreator
            { fromProjectToModule =
                Rule.initContextCreator (\lookupTable moduleName types -> { lookupTable = lookupTable, moduleName = moduleName, types = types })
                    |> Rule.withModuleNameLookupTable
                    |> Rule.withModuleName
            , fromModuleToProject = Rule.initContextCreator (\{ moduleName, types } -> Dict.filter (\( definedIn, _ ) _ -> definedIn == moduleName) types)
            , foldProjectContexts = Dict.union
            }
        |> Rule.withContextFromImportedModules
        |> Rule.fromProjectRuleSchema


type alias Context =
    { lookupTable : ModuleNameLookupTable, moduleName : ModuleName, types : Types }


{-| The variants of each.
-}
type alias Types =
    Dict ( ModuleName, String ) (Set String)


typesIn : ModuleName -> List (Node Declaration) -> Types
typesIn moduleName =
    List.filterMap
        (\declaration ->
            case Node.value declaration of
                Declaration.CustomTypeDeclaration { name, constructors } ->
                    Just ( ( moduleName, Node.value name ), List.map (Node.value >> .name >> Node.value) constructors |> Set.fromList )

                _ ->
                    Nothing
        )
        >> Dict.fromList


check : Context -> Declaration -> List (Rule.Error {})
check context declaration =
    case declaration of
        Declaration.FunctionDeclaration function ->
            let
                { name, expression } =
                    Node.value function.declaration
            in
            if String.startsWith "all" (Node.value name) then
                case listedType context function |> Maybe.andThen (\listed -> Dict.get listed context.types) of
                    Just variants ->
                        case Set.diff variants (namesIn expression) |> Set.toList of
                            [] ->
                                []

                            missing ->
                                [ Rule.error
                                    { message = "`" ++ Node.value name ++ "` lacks " ++ String.join ", " missing
                                    , details = [ "Add what is missing, or give the list a name that does not start with “all”." ]
                                    }
                                    (Node.range name)
                                ]

                    Nothing ->
                        []

            else
                []

        _ ->
            []


listedType : Context -> Function -> Maybe ( ModuleName, String )
listedType context { signature } =
    case Maybe.map (Node.value >> .typeAnnotation >> Node.value) signature of
        Just (TypeAnnotation.Typed container [ item ]) ->
            if List.member (Tuple.second (Node.value container)) [ "List", "NonEmpty" ] then
                typeName context item

            else
                Nothing

        _ ->
            Nothing


typeName : Context -> Node TypeAnnotation -> Maybe ( ModuleName, String )
typeName { lookupTable, moduleName } annotation =
    case Node.value annotation of
        TypeAnnotation.Typed name _ ->
            ModuleNameLookupTable.moduleNameFor lookupTable name
                |> Maybe.map
                    (\definedIn ->
                        ( if List.isEmpty definedIn then
                            moduleName

                          else
                            definedIn
                        , Tuple.second (Node.value name)
                        )
                    )

        _ ->
            Nothing


namesIn : Node Expression -> Set String
namesIn expression =
    case Node.value expression of
        Expression.FunctionOrValue _ name ->
            Set.singleton name

        Expression.Application parts ->
            together parts

        Expression.OperatorApplication _ _ left right ->
            together [ left, right ]

        Expression.ListExpr items ->
            together items

        Expression.TupledExpression items ->
            together items

        Expression.ParenthesizedExpression inner ->
            namesIn inner

        _ ->
            Set.empty


together : List (Node Expression) -> Set String
together =
    List.map namesIn >> List.foldl Set.union Set.empty
