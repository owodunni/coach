module Workouts.Composer exposing (after, compose, find)

{-| Puts new workouts together from the blocks, for a filter.
-}

import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Workout as Workout exposing (Workout)


{-| One workout for every main block that fits. The number, such as the day, changes what comes
with it.
-}
compose : Int -> Filter -> List Block -> List Workout
compose number filter blocks =
    let
        fitting : List Block
        fitting =
            List.filter (Filter.fitsBlock filter) blocks
    in
    fitting
        |> List.filter (\block -> Block.isMain block && block.company == filter.company)
        |> List.indexedMap (\index main -> composeAround main (number + index) filter fitting)
        |> List.filterMap fromBlocks


{-| What matters most comes first, for as long as there is time: a warm-up, another main block, and
then the skills. Only the warm-up can do without a pairing.
-}
composeAround : Block -> Int -> Filter -> List Block -> List Block
composeAround main number filter blocks =
    let
        warmUps : List Block
        warmUps =
            List.filter (.kind >> (==) WarmUp) blocks

        addSkill : Block -> List Block -> List Block
        addSkill mainBlock =
            add (List.filter (\block -> block.kind == SkillBlock && Block.arePaired block mainBlock) blocks)

        add : List Block -> List Block -> List Block
        add candidates chosen =
            candidates
                |> List.filter (\block -> Filter.hasTimeFor filter (block :: chosen) && not (List.member block chosen))
                |> pick number
                |> Maybe.map (\block -> addInOrder block chosen)
                |> Maybe.withDefault chosen

        withWarmUp : List Block
        withWarmUp =
            case List.filter (Block.arePaired main) warmUps of
                [] ->
                    add warmUps [ main ]

                paired ->
                    add paired [ main ]

        withOtherMain : List Block
        withOtherMain =
            add (List.filter (\block -> Block.isMain block && block.kind /= main.kind && Block.arePaired block main) blocks) withWarmUp
    in
    List.foldl addSkill withOtherMain (List.filter Block.isMain withOtherMain)


{-| Strength comes before a metcon, while you are fresh.
-}
addInOrder : Block -> List Block -> List Block
addInOrder block blocks =
    if block.kind == Main Strength then
        List.foldl Workout.insert [] (block :: blocks)

    else
        Workout.insert block blocks


pick : Int -> List a -> Maybe a
pick number items =
    items |> List.drop (modBy (max 1 (List.length items)) number) |> List.head


{-| It goes by the names of its main blocks. Its id says which blocks it has, so that its address
is enough to find it again.
-}
fromBlocks : List Block -> Maybe Workout
fromBlocks blocks =
    Workout.arrange blocks
        |> Result.toMaybe
        |> Maybe.map
            (\arranged ->
                { id = String.join separator (idStart :: List.map .id blocks)
                , name = List.filter Block.isMain blocks |> List.map .name |> String.join " and "
                , blocks = arranged
                }
            )


idStart : String
idStart =
    "blocks"


{-| No other id has one, and no server rewrites it in an address, as Cloudflare does with a plus.
-}
separator : String
separator =
    "_"


find : String -> List Block -> Maybe Workout
find id blocks =
    case String.split separator id of
        start :: ids ->
            if start == idStart then
                ids
                    |> List.filterMap (\blockId -> blocks |> List.filter (\block -> block.id == blockId) |> List.head)
                    |> fromBlocks
                    |> Maybe.andThen
                        (\found ->
                            if found.id == id then
                                Just found

                            else
                                Nothing
                        )

            else
                Nothing

        [] ->
            Nothing


{-| The next one, and the first again after the last. Nothing when there is no other.
-}
after : String -> List Workout -> Maybe Workout
after current workouts =
    let
        isAnother : Workout -> Bool
        isAnother { id } =
            id /= current
    in
    dropUntil current workouts
        ++ workouts
        |> List.filter isAnother
        |> List.head


dropUntil : String -> List Workout -> List Workout
dropUntil id workouts =
    case workouts of
        first :: others ->
            if first.id == id then
                others

            else
                dropUntil id others

        [] ->
            []
