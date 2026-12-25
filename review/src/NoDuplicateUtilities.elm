module NoDuplicateUtilities exposing (rule)

import Dict exposing (Dict)
import Review.FilePattern as FilePattern
import Review.Rule as Rule exposing (Rule)
import Set exposing (Set)
import StyleSheet exposing (Utility)


{-| Two utilities that do the same are one utility, unless a platform styles both, and so tells them apart.
-}
rule : Rule
rule =
    Rule.newProjectRuleSchema "NoDuplicateUtilities" ()
        |> Rule.withExtraFilesProjectVisitor (\files () -> ( check files, () )) [ FilePattern.include "src/**/*.css" ]
        |> Rule.fromProjectRuleSchema


designSystem : String
designSystem =
    "src/style.css"


check : Dict String { fileKey : Rule.ExtraFileKey, content : String } -> List (Rule.Error scope)
check files =
    let
        selectedByPlatform : Set String
        selectedByPlatform =
            Dict.remove designSystem files |> Dict.values |> List.concatMap (.content >> StyleSheet.selectors) |> List.map .text |> Set.fromList

        isToldApart : Utility -> Bool
        isToldApart { name } =
            Set.member ("." ++ name) selectedByPlatform

        isDuplicate : Utility -> Utility -> Bool
        isDuplicate utility other =
            utility.body == other.body && not (isToldApart utility && isToldApart other)
    in
    case Dict.get designSystem files of
        Just { fileKey, content } ->
            StyleSheet.utilities content
                |> List.foldl
                    (\utility ( earlier, errors ) ->
                        ( utility :: earlier
                        , (List.filter (isDuplicate utility) earlier |> List.take 1 |> List.map (duplicate fileKey utility)) ++ errors
                        )
                    )
                    ( [], [] )
                |> Tuple.second

        Nothing ->
            []


duplicate : Rule.ExtraFileKey -> Utility -> Utility -> Rule.Error scope
duplicate fileKey { name, range } other =
    Rule.errorForExtraFile fileKey
        { message = "`" ++ name ++ "` does the same as `" ++ other.name ++ "`"
        , details = [ "Use `" ++ other.name ++ "` in both places, and give it a name that fits both." ]
        }
        range
