module Workouts.WorkoutId exposing (Made(..), Replaced, asSaved, composed, isComposed, read, replacedIn, withSubstitutes, withWarmUp)

{-| The id of a workout that Coach made says what it is made of, so that it can be made again.
-}

import Id exposing (BlockId, ExerciseId, WorkoutId)
import NonEmpty exposing (NonEmpty)
import Workouts.BlockId as BlockId


type Made
    = AsSaved
    | Composed (NonEmpty BlockId)
    | WarmedUp { warmUp : BlockId, workout : WorkoutId }
    | WithSubstitutes { workout : WorkoutId, replaced : List Replaced }


{-| In the block with that number, counted from zero.
-}
type alias Replaced =
    { block : Int, exercise : ExerciseId, substitute : ExerciseId }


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


read : WorkoutId -> Made
read id =
    case String.split separator (Id.toString id) of
        "" :: first :: others ->
            Composed ( Id.fromString first, List.map Id.fromString others )

        warmUp :: first :: others ->
            WarmedUp { warmUp = Id.fromString warmUp, workout = Id.fromString (String.join separator (first :: others)) }

        _ ->
            readSubstitutes id


readSubstitutes : WorkoutId -> Made
readSubstitutes id =
    case String.split substitutesSeparator (Id.toString id) of
        workout :: first :: others ->
            WithSubstitutes { workout = Id.fromString workout, replaced = List.filterMap toReplaced (first :: others) }

        _ ->
            AsSaved


toReplaced : String -> Maybe Replaced
toReplaced text =
    case String.split arrow text of
        [ block, exercise, substitute ] ->
            String.toInt block |> Maybe.map (\number -> { block = number, exercise = Id.fromString exercise, substitute = Id.fromString substitute })

        _ ->
            Nothing


{-| Without the warm-up and the substitutes that Coach put in.
-}
asSaved : WorkoutId -> WorkoutId
asSaved id =
    case read id of
        WarmedUp { workout } ->
            asSaved workout

        WithSubstitutes { workout } ->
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

        WithSubstitutes { replaced } ->
            others ++ List.map .exercise replaced

        Composed blocks ->
            others ++ List.concatMap replacedInBlock (NonEmpty.toList blocks)

        AsSaved ->
            others


replacedInBlock : BlockId -> List ExerciseId
replacedInBlock =
    BlockId.read >> Maybe.map .replaced >> Maybe.withDefault [] >> List.map .exercise


isComposed : WorkoutId -> Bool
isComposed id =
    case read id of
        Composed _ ->
            True

        WarmedUp { workout } ->
            isComposed workout

        WithSubstitutes _ ->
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


arrow : String
arrow =
    "--"
