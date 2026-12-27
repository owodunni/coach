module Workouts.WarmedUp exposing (add, find, idWithout, without)

{-| A workout of today with a warm-up that Coach put in front of it. It is not saved: its id says what it is made of.
-}

import NonEmpty
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Workout as Workout exposing (Original, Workout)


{-| A workout that has one already stays as it is, and so does a remix with other blocks than its original: the
athlete chose those. There is none either when the filter leaves no time for it. The number, such as the day, says
which of those that fit comes.
-}
add : { number : Int, filter : Filter, warmUps : List Block } -> Workout -> Workout
add { number, filter, warmUps } workout =
    let
        blocks : List Block
        blocks =
            NonEmpty.toList workout.blocks

        isPaired : Block -> Bool
        isPaired warmUp =
            List.any (Block.arePaired warmUp) blocks
    in
    if List.any (.kind >> (==) WarmUp) blocks || Workout.hasOtherBlocks workout then
        workout

    else
        let
            withTime : List Block -> List Block
            withTime =
                List.filter (\warmUp -> Filter.hasTimeFor filter (warmUp :: blocks))
        in
        [ List.filter isPaired warmUps, List.filter (.pairings >> List.isEmpty) warmUps ]
            |> List.filterMap (withTime >> NonEmpty.fromList)
            |> List.head
            |> Maybe.map (\fitting -> startWith (NonEmpty.getCycling number fitting) workout)
            |> Maybe.withDefault workout


startWith : Block -> Workout -> Workout
startWith warmUp workout =
    let
        toId : String -> String
        toId id =
            warmUp.id ++ separator ++ id

        ( first, others ) =
            workout.blocks
    in
    { workout
        | id = toId workout.id
        , blocks = ( warmUp, first :: others )
        , remix =
            workout.remix
                |> Maybe.map
                    (\{ original, changes } ->
                        { original = { original | id = toId original.id, blocks = { id = warmUp.id, name = warmUp.name } :: original.blocks }
                        , changes = List.map (Tuple.mapFirst ((+) 1)) changes
                        }
                    )
    }


find : { findWorkout : String -> Maybe Workout, findBlock : String -> Maybe Block } -> String -> Maybe Workout
find { findWorkout, findBlock } id =
    parts id
        |> Maybe.andThen (\{ warmUp, workout } -> Maybe.map2 startWith (findBlock warmUp) (findWorkout workout))


{-| The original as it is without the warm-up that Coach put in it, once you removed that. A composed workout has
one of those too, and is found by the blocks that are left.
-}
without : { before : List Block, after : List Block } -> Original -> Original
without { before, after } original =
    let
        isRemoved : String -> Bool
        isRemoved warmUp =
            List.any (\{ id, kind } -> id == warmUp && kind == WarmUp) before
                && not (List.any (\{ id } -> id == warmUp) after)

        startingWith : String -> List String -> Original
        startingWith warmUp idsLeft =
            if isRemoved warmUp && not (List.isEmpty idsLeft) then
                { original | id = String.join separator idsLeft, blocks = List.drop 1 original.blocks }

            else
                original
    in
    case String.split separator original.id of
        "" :: warmUp :: first :: others ->
            startingWith warmUp ("" :: first :: others)

        warmUp :: others ->
            startingWith warmUp others

        [] ->
            original


idWithout : String -> String
idWithout id =
    parts id |> Maybe.map .workout |> Maybe.withDefault id


{-| The id of a composed workout starts with the separator, and no other id has it.
-}
parts : String -> Maybe { warmUp : String, workout : String }
parts id =
    case String.split separator id of
        warmUp :: first :: others ->
            if warmUp == "" then
                Nothing

            else
                Just { warmUp = warmUp, workout = String.join separator (first :: others) }

        _ ->
            Nothing


{-| The server allows it in no id.
-}
separator : String
separator =
    "_"
