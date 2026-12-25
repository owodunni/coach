module OnlyDesignSystemSelectors exposing (rule)

import Dict exposing (Dict)
import Review.FilePattern as FilePattern
import Review.Rule as Rule exposing (Rule)
import Set exposing (Set)
import StyleSheet exposing (Selector)


{-| A platform changes the values of the design system. Where that is not enough, its style sheet may
only select what src/style.css made for it. A rule on `.px-4` would change with the padding of a view.
-}
rule : Rule
rule =
    Rule.newProjectRuleSchema "OnlyDesignSystemSelectors" ()
        |> Rule.withExtraFilesProjectVisitor (\files () -> ( check files, () )) [ FilePattern.include "src/**/*.css" ]
        |> Rule.fromProjectRuleSchema


designSystem : String
designSystem =
    "src/style.css"


check : Dict String { fileKey : Rule.ExtraFileKey, content : String } -> List (Rule.Error scope)
check files =
    let
        utilities : Set String
        utilities =
            Dict.get designSystem files
                |> Maybe.map (.content >> StyleSheet.utilities >> List.map .name >> Set.fromList)
                |> Maybe.withDefault Set.empty
    in
    Dict.remove designSystem files
        |> Dict.values
        |> List.concatMap
            (\{ fileKey, content } ->
                StyleSheet.selectors content
                    |> List.filter (.text >> isAllowed utilities >> not)
                    |> List.map (notAllowed fileKey)
            )


isAllowed : Set String -> String -> Bool
isAllowed utilities selector =
    case String.uncons selector of
        Just ( '.', class ) ->
            Set.member class utilities

        Just ( '[', attribute ) ->
            List.any (\prefix -> String.startsWith prefix attribute) [ "data-", "aria-" ]

        _ ->
            String.startsWith ":" selector || String.endsWith "%" selector || List.member selector (elements ++ keyframes)


elements : List String
elements =
    [ "body", "a", "button", "span" ]


keyframes : List String
keyframes =
    [ "from", "to" ]


notAllowed : Rule.ExtraFileKey -> Selector -> Rule.Error scope
notAllowed fileKey { text, range } =
    Rule.errorForExtraFile fileKey
        { message = "`" ++ text ++ "` is not there for a platform to change"
        , details =
            [ "Give a role or a material another value. If that is not enough, add an `@utility` to src/style.css, named after what it is for, and use it in the view and here."
            , "docs/design.md explains how a platform changes the design system."
            ]
        }
        range
