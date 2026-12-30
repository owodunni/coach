module Workouts.WorkoutId exposing (Made(..), Replaced, ReplacedBlock, asSaved, composed, isComposed, read, replacedBlocksIn, replacedIn, withBlock, withSubstitutes, withWarmUp)

{-| The id of a workout that Coach made says what it is made of, so that it can be made again.
-}

import Id exposing (BlockId, ExerciseId, WorkoutId)
import NonEmpty exposing (NonEmpty)
import Workouts.BlockId as BlockId


type Made
    = AsSaved
    | Composed (NonEmpty BlockId)
    | WarmedUp { warmUp : BlockId, workout : WorkoutId }
    | WithoutAvoided { workout : WorkoutId, exercises : List Replaced, blocks : List ReplacedBlock }


{-| In the block with that number, counted from zero.
-}
type alias Replaced =
    { block : Int, exercise : ExerciseId, substitute : ExerciseId }


{-| By nothing when Coach left the block out.
-}
type alias ReplacedBlock =
    { block : BlockId, by : Maybe BlockId }


{-| It starts with the separator, so that a workout of a single block does not have the id of one in the library.
-}
composed : NonEmpty BlockId -> WorkoutId
composed blocks =
    "" :: List.map Id.toString (NonEmpty.toList blocks) |> String.join separator |> Id.fromString


withWarmUp : BlockId -> WorkoutId -> WorkoutId
withWarmUp warmUp workout =
    Id.toString warmUp ++ separator ++ Id.toString workout |> Id.fromString


withSubstitutes : List Replaced -> WorkoutId -> WorkoutId
withSubstitutes replaced workout =
    Id.toString workout
        :: List.map (\{ block, exercise, substitute } -> String.join arrow [ String.fromInt block, Id.toString exercise, Id.toString substitute ]) replaced
        |> String.join substitutesSeparator
        |> Id.fromString


{-| The substitutes come before it, because their numbers are those of the blocks before one is left out.
-}
withBlock : ReplacedBlock -> WorkoutId -> WorkoutId
withBlock ({ block } as replaced) id =
    case read id of
        WarmedUp { warmUp, workout } ->
            if warmUp == block then
                workout

            else
                withWarmUp warmUp (withBlockBesidesWarmUp replaced workout)

        Composed _ ->
            withBlockBesidesWarmUp replaced id

        WithoutAvoided _ ->
            withBlockBesidesWarmUp replaced id

        AsSaved ->
            withBlockBesidesWarmUp replaced id


withBlockBesidesWarmUp : ReplacedBlock -> WorkoutId -> WorkoutId
withBlockBesidesWarmUp { block, by } id =
    let
        added : () -> WorkoutId
        added () =
            String.join blocksSeparator [ Id.toString id, Id.toString block, by |> Maybe.map Id.toString |> Maybe.withDefault "" ] |> Id.fromString
    in
    case read id of
        Composed blocks ->
            NonEmpty.toList blocks
                |> List.filterMap
                    (\each ->
                        if each == block then
                            by

                        else
                            Just each
                    )
                |> NonEmpty.fromList
                |> Maybe.map composed
                |> Maybe.withDefault id

        WarmedUp _ ->
            added ()

        WithoutAvoided _ ->
            added ()

        AsSaved ->
            added ()


read : WorkoutId -> Made
read id =
    case String.split separator (Id.toString id) of
        "" :: first :: others ->
            Composed ( Id.fromString first, List.map Id.fromString others )

        warmUp :: first :: others ->
            WarmedUp { warmUp = Id.fromString warmUp, workout = Id.fromString (String.join separator (first :: others)) }

        _ ->
            readWithoutAvoided id


readWithoutAvoided : WorkoutId -> Made
readWithoutAvoided id =
    case String.split blocksSeparator (Id.toString id) of
        first :: blocks ->
            case String.split substitutesSeparator first of
                workout :: exercises ->
                    if List.isEmpty exercises && List.isEmpty blocks then
                        AsSaved

                    else
                        WithoutAvoided { workout = Id.fromString workout, exercises = List.filterMap toReplaced exercises, blocks = toReplacedBlocks [] blocks }

                [] ->
                    AsSaved

        [] ->
            AsSaved


toReplacedBlocks : List ReplacedBlock -> List String -> List ReplacedBlock
toReplacedBlocks before texts =
    case texts of
        block :: by :: others ->
            toReplacedBlocks
                (before
                    ++ [ { block = Id.fromString block
                         , by =
                            if by == "" then
                                Nothing

                            else
                                Just (Id.fromString by)
                         }
                       ]
                )
                others

        _ ->
            before


toReplaced : String -> Maybe Replaced
toReplaced text =
    case String.split arrow text of
        [ block, exercise, substitute ] ->
            String.toInt block |> Maybe.map (\number -> { block = number, exercise = Id.fromString exercise, substitute = Id.fromString substitute })

        _ ->
            Nothing


{-| Without the warm-up that Coach put in it, and with what it replaced.
-}
asSaved : WorkoutId -> WorkoutId
asSaved id =
    case read id of
        WarmedUp { workout } ->
            asSaved workout

        WithoutAvoided { workout } ->
            workout

        Composed _ ->
            id

        AsSaved ->
            id


{-| What Coach put a substitute in for, also inside its blocks. What you saved yourself says nothing about that.
-}
replacedIn : WorkoutId -> List ExerciseId
replacedIn =
    replacedBesides []


replacedBesides : List ExerciseId -> WorkoutId -> List ExerciseId
replacedBesides others id =
    case read id of
        WarmedUp { warmUp, workout } ->
            replacedBesides (others ++ replacedInBlock warmUp) workout

        WithoutAvoided { exercises, blocks } ->
            others ++ List.map .exercise exercises ++ List.concatMap (.by >> Maybe.map replacedInBlock >> Maybe.withDefault []) blocks

        Composed blocks ->
            others ++ List.concatMap replacedInBlock (NonEmpty.toList blocks)

        AsSaved ->
            others


replacedInBlock : BlockId -> List ExerciseId
replacedInBlock =
    BlockId.read >> Maybe.map .replaced >> Maybe.withDefault [] >> List.map .exercise


{-| The blocks of a workout that Coach replaced or left out.
-}
replacedBlocksIn : WorkoutId -> List BlockId
replacedBlocksIn id =
    case read id of
        WarmedUp { workout } ->
            replacedBlocksIn workout

        WithoutAvoided { blocks } ->
            List.map .block blocks

        Composed _ ->
            []

        AsSaved ->
            []


isComposed : WorkoutId -> Bool
isComposed id =
    case read id of
        Composed _ ->
            True

        WarmedUp { workout } ->
            isComposed workout

        WithoutAvoided _ ->
            False

        AsSaved ->
            False


{-| The server allows it in no id, and leaves it as it is in an address, unlike a plus.
-}
separator : String
separator =
    "_"


{-| The server allows these in no id either.
-}
substitutesSeparator : String
substitutesSeparator =
    "~"


{-| Nor this one. An address keeps it as it is too.
-}
blocksSeparator : String
blocksSeparator =
    "!"


arrow : String
arrow =
    "--"
