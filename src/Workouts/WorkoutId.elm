module Workouts.WorkoutId exposing (Made(..), composed, isComposed, read, withWarmUp)

{-| The id of a workout that Coach made says what it is made of, so that it can be made again.
-}

import Id exposing (BlockId, WorkoutId)
import NonEmpty exposing (NonEmpty)


type Made
    = AsSaved
    | Composed (NonEmpty BlockId)
    | WarmedUp { warmUp : BlockId, workout : WorkoutId }


{-| It starts with the separator, so that a workout of a single block does not have the id of one in the library.
-}
composed : NonEmpty BlockId -> WorkoutId
composed blocks =
    "" :: List.map Id.toString (NonEmpty.toList blocks) |> String.join separator |> Id.fromString


withWarmUp : BlockId -> WorkoutId -> WorkoutId
withWarmUp warmUp workout =
    Id.toString warmUp ++ separator ++ Id.toString workout |> Id.fromString


read : WorkoutId -> Made
read id =
    case String.split separator (Id.toString id) of
        "" :: first :: others ->
            Composed ( Id.fromString first, List.map Id.fromString others )

        warmUp :: first :: others ->
            WarmedUp { warmUp = Id.fromString warmUp, workout = Id.fromString (String.join separator (first :: others)) }

        _ ->
            AsSaved


isComposed : WorkoutId -> Bool
isComposed id =
    case read id of
        Composed _ ->
            True

        WarmedUp { workout } ->
            isComposed workout

        AsSaved ->
            False


{-| The server allows it in no id, and leaves it as it is in an address, unlike a plus.
-}
separator : String
separator =
    "_"
