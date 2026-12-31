module Workouts.BlockId exposing (Replaced, isVersionOf, read, replacedIn, withSubstitutes, withoutSubstitutes)

{-| The id of a block with substitutes says which exercises they replace.
-}

import Id exposing (BlockId, ExerciseId)


type alias Replaced =
    { exercise : ExerciseId, substitute : ExerciseId }


withSubstitutes : List Replaced -> BlockId -> BlockId
withSubstitutes replaced block =
    Id.toString block :: List.map fromReplaced replaced |> String.join separator |> Id.fromString


withoutSubstitutes : BlockId -> BlockId
withoutSubstitutes id =
    read id |> Maybe.map .block |> Maybe.withDefault id


fromReplaced : Replaced -> String
fromReplaced { exercise, substitute } =
    Id.toString exercise ++ arrow ++ Id.toString substitute


{-| Nothing when what it says to replace makes no sense, as an address can say anything.
-}
read : BlockId -> Maybe { block : BlockId, replaced : List Replaced }
read id =
    case String.split separator (Id.toString id) of
        block :: replaced ->
            List.foldr (toReplaced >> Maybe.map2 (::)) (Just []) replaced
                |> Maybe.map (\each -> { block = Id.fromString block, replaced = each })

        [] ->
            Nothing


replacedIn : BlockId -> List ExerciseId
replacedIn =
    read >> Maybe.map .replaced >> Maybe.withDefault [] >> List.map .exercise


toReplaced : String -> Maybe Replaced
toReplaced text =
    case String.split arrow text of
        [ exercise, substitute ] ->
            Just { exercise = Id.fromString exercise, substitute = Id.fromString substitute }

        _ ->
            Nothing


{-| The same block, also when it has more substitutes.
-}
isVersionOf : BlockId -> BlockId -> Bool
isVersionOf block id =
    Maybe.map2
        (\wanted found -> found.block == wanted.block && List.all (\each -> List.member each found.replaced) wanted.replaced)
        (read block)
        (read id)
        |> Maybe.withDefault (block == id)


{-| The server allows it in no id.
-}
separator : String
separator =
    "~"


{-| The server allows this in no id either.
-}
arrow : String
arrow =
    "--"
