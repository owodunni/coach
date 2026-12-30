module Workouts.WorkoutId exposing (Made(..), Replaced, ReplacedBlock, asSaved, composed, firstComposed, hasSubstitute, isComposed, read, replacedBlocksIn, replacedIn, withBlock, withSubstitutes, withWarmUp)

{-| The id of a workout that Coach made says what it is made of, so that it can be made again.
-}

import Id exposing (BlockId, ExerciseId, WorkoutId)
import NonEmpty exposing (NonEmpty)
import Workouts.BlockId as BlockId


type Made
    = AsSaved
    | Composed (NonEmpty BlockId)
    | WarmedUp { warmUp : BlockId, workout : WorkoutId }
    | MadePossible { workout : WorkoutId, exercises : List Replaced, blocks : List ReplacedBlock }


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

        MadePossible _ ->
            withBlockBesidesWarmUp replaced id

        AsSaved ->
            withBlockBesidesWarmUp replaced id


withBlockBesidesWarmUp : ReplacedBlock -> WorkoutId -> WorkoutId
withBlockBesidesWarmUp { block, by } id =
    String.join blocksSeparator [ Id.toString id, Id.toString block, by |> Maybe.map Id.toString |> Maybe.withDefault "" ] |> Id.fromString


read : WorkoutId -> Made
read id =
    case String.split separator (Id.toString id) of
        "" :: first :: others ->
            case readMadePossible id of
                AsSaved ->
                    Composed ( Id.fromString first, List.map Id.fromString others )

                made ->
                    made

        warmUp :: first :: others ->
            WarmedUp { warmUp = Id.fromString warmUp, workout = Id.fromString (String.join separator (first :: others)) }

        _ ->
            readMadePossible id


readMadePossible : WorkoutId -> Made
readMadePossible id =
    case String.split blocksSeparator (Id.toString id) of
        first :: blocks ->
            let
                -- The blocks of a composed workout can have substitutes of their own, without a number.
                ( exercises, workout ) =
                    String.split substitutesSeparator first |> List.partition (toReplaced >> (/=) Nothing)
            in
            if List.isEmpty exercises && List.isEmpty blocks then
                AsSaved

            else
                MadePossible
                    { workout = Id.fromString (String.join substitutesSeparator workout)
                    , exercises = List.filterMap toReplaced exercises
                    , blocks = toReplacedBlocks [] blocks
                    }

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

        MadePossible { workout } ->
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

        MadePossible { workout, exercises, blocks } ->
            replacedBesides (others ++ List.map .exercise exercises ++ List.concatMap (.by >> Maybe.map replacedInBlock >> Maybe.withDefault []) blocks) workout

        Composed blocks ->
            others ++ List.concatMap replacedInBlock (NonEmpty.toList blocks)

        AsSaved ->
            others


replacedInBlock : BlockId -> List ExerciseId
replacedInBlock =
    BlockId.read >> Maybe.map .replaced >> Maybe.withDefault [] >> List.map .exercise


{-| That Coach put in a workout from the library or of your own. In a composed workout it is part of the prescription.
-}
hasSubstitute : WorkoutId -> Bool
hasSubstitute id =
    case read id of
        WarmedUp { workout } ->
            hasSubstitute workout

        MadePossible { exercises } ->
            not (List.isEmpty exercises)

        Composed _ ->
            False

        AsSaved ->
            False


{-| The blocks of a workout that Coach replaced or left out.
-}
replacedBlocksIn : WorkoutId -> List BlockId
replacedBlocksIn id =
    case read id of
        WarmedUp { workout } ->
            replacedBlocksIn workout

        MadePossible { blocks } ->
            List.map .block blocks

        Composed _ ->
            []

        AsSaved ->
            []


isComposed : WorkoutId -> Bool
isComposed id =
    firstComposed id /= Nothing


{-| The first block of a composed workout.
-}
firstComposed : WorkoutId -> Maybe BlockId
firstComposed id =
    case read id of
        Composed ( first, _ ) ->
            Just first

        WarmedUp { workout } ->
            firstComposed workout

        MadePossible { workout } ->
            firstComposed workout

        AsSaved ->
            Nothing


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
