module OnlyDesignSystemClasses exposing (rule)

import DesignSystem exposing (DesignSystem, Problem(..))
import Dict
import Elm.Syntax.Expression as Expression exposing (Expression)
import Elm.Syntax.Node as Node exposing (Node(..))
import Elm.Syntax.Range exposing (Range)
import Review.FilePattern as FilePattern
import Review.ModuleNameLookupTable as ModuleNameLookupTable exposing (ModuleNameLookupTable)
import Review.Rule as Rule exposing (Rule)


{-| Views get their looks from the design system in src/style.css. The rule reads the roles from there,
so a new one needs no change here. Classes must be written in `Attr.class` itself, because a string
that comes from elsewhere cannot be checked.
-}
rule : Rule
rule =
    Rule.newProjectRuleSchema "OnlyDesignSystemClasses" DesignSystem.none
        |> Rule.withExtraFilesProjectVisitor
            (\files _ -> ( [], files |> Dict.values |> List.map .content |> String.join "\n" |> DesignSystem.fromStyleSheet ))
            [ FilePattern.include "src/style.css" ]
        |> Rule.withModuleVisitor (Rule.withExpressionEnterVisitor visitExpression)
        |> Rule.withModuleContextUsingContextCreator
            { fromProjectToModule = moduleContext
            , fromModuleToProject = Rule.initContextCreator .designSystem
            , foldProjectContexts = \_ designSystem -> designSystem
            }
        |> Rule.fromProjectRuleSchema


type alias Context =
    { lookupTable : ModuleNameLookupTable
    , designSystem : DesignSystem
    , checked : Maybe Range
    }


moduleContext : Rule.ContextCreator DesignSystem Context
moduleContext =
    Rule.initContextCreator (\lookupTable designSystem -> { lookupTable = lookupTable, designSystem = designSystem, checked = Nothing })
        |> Rule.withModuleNameLookupTable


visitExpression : Node Expression -> Context -> ( List (Rule.Error {}), Context )
visitExpression node context =
    case Node.value node of
        Expression.Application (function :: arguments) ->
            case ( attribute context function, List.map Node.value arguments ) of
                ( Just "class", [ _ ] ) ->
                    ( List.concatMap (checkClasses context.designSystem) arguments, checked function context )

                ( Just "style", (Expression.Literal property) :: _ ) ->
                    ( if List.member property [ "clip-path", "flex-grow" ] then
                        []

                      else
                        [ outsideDesignSystem (Node.range node) ]
                    , checked function context
                    )

                ( Just "fill", colour ) ->
                    ( checkDrawnColour node colour, context )

                ( Just "stroke", colour ) ->
                    ( checkDrawnColour node colour, context )

                ( Just "property", (Expression.Literal "className") :: _ ) ->
                    ( [ outsideDesignSystem (Node.range node) ], context )

                ( Just "attribute", (Expression.Literal name) :: _ ) ->
                    ( if List.member name [ "class", "style" ] then
                        [ outsideDesignSystem (Node.range node) ]

                      else
                        []
                    , context
                    )

                _ ->
                    ( [], context )

        Expression.FunctionOrValue _ _ ->
            ( case attribute context node of
                Just name ->
                    if List.member name [ "class", "style", "classList" ] && context.checked /= Just (Node.range node) then
                        [ cannotCheck (Node.range node) ]

                    else
                        []

                Nothing ->
                    []
            , context
            )

        _ ->
            ( [], context )


{-| A drawing takes its colour from the text around it.
-}
checkDrawnColour : Node Expression -> List Expression -> List (Rule.Error {})
checkDrawnColour node colour =
    if List.member colour [ [ Expression.Literal "none" ], [ Expression.Literal "currentColor" ] ] then
        []

    else
        [ outsideDesignSystem (Node.range node) ]


checked : Node a -> Context -> Context
checked function context =
    { context | checked = Just (Node.range function) }


attribute : Context -> Node Expression -> Maybe String
attribute { lookupTable } node =
    case Node.value node of
        Expression.FunctionOrValue _ name ->
            if List.member (ModuleNameLookupTable.moduleNameFor lookupTable node) [ Just [ "Html", "Attributes" ], Just [ "Svg", "Attributes" ] ] then
                Just name

            else
                Nothing

        _ ->
            Nothing


checkClasses : DesignSystem -> Node Expression -> List (Rule.Error {})
checkClasses designSystem (Node range expression) =
    case expression of
        Expression.Literal classes ->
            classes
                |> String.words
                |> List.filter (not << String.isEmpty)
                |> List.filterMap (\class -> DesignSystem.check designSystem class |> Maybe.map (notAllowed designSystem range class))

        Expression.ParenthesizedExpression inner ->
            checkClasses designSystem inner

        Expression.IfBlock _ whenTrue whenFalse ->
            List.concatMap (checkClasses designSystem) [ whenTrue, whenFalse ]

        Expression.CaseExpression { cases } ->
            List.concatMap (Tuple.second >> checkClasses designSystem) cases

        _ ->
            [ cannotCheck range ]


notAllowed : DesignSystem -> Range -> String -> Problem -> Rule.Error {}
notAllowed designSystem range class problem =
    Rule.error
        { message = "`" ++ class ++ "` is not in the design system"
        , details =
            [ case problem of
                DarkInView ->
                    "Give the colour a dark value in src/style.css instead."

                MadeUpValue ->
                    "Give the value a role in src/style.css, named after what it is for, and use the class it makes."

                NotInDesignSystem ->
                    case DesignSystem.rolesFor designSystem class of
                        [] ->
                            "src/style.css has nothing like it. How a thing is painted belongs in a material there."

                        roles ->
                            "Use one of these, or add a role to src/style.css: " ++ String.join ", " roles ++ "."
            , "docs/design.md explains the design system. If the class only places things, and has nothing to do with looks, add it to review/src/DesignSystem.elm."
            ]
        }
        range


cannotCheck : Range -> Rule.Error {}
cannotCheck =
    Rule.error
        { message = "Write the classes out in `Attr.class`"
        , details =
            [ "Only literal strings can be checked against the design system, alone or in an `if` or `case`. Pass an `Html.Attribute msg` around instead of a string."
            ]
        }


outsideDesignSystem : Range -> Rule.Error {}
outsideDesignSystem =
    Rule.error
        { message = "This goes around the design system"
        , details =
            [ "Use `Attr.class` with the roles and materials of src/style.css. docs/design.md explains them." ]
        }
