module Workouts.Composer exposing (after, compose, find)

{-| Puts new workouts together from the blocks, for a filter.
-}

import Distinct
import Exercises.Exercise exposing (Exercise)
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Filter as Filter exposing (Filter)
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout as Workout exposing (Workout)


{-| One workout for every main block that fits, unless it stays too short. The number, such as
the day, changes what comes with it, and which substitutes a metcon has.
-}
compose : Int -> Filter -> { library | exercises : List Exercise, blocks : List Block } -> List Workout
compose number filter library =
    let
        fitting : List Block
        fitting =
            library.blocks
                |> List.indexedMap (\index -> versions library filter >> pick (number + index))
                |> List.filterMap identity
    in
    fitting
        |> List.filter (\block -> Block.isMain block && block.company == filter.company)
        |> List.indexedMap (\index main -> composeAround main (number + index) filter fitting)
        |> List.filterMap fromBlocks
        |> List.filter (Filter.matches filter)
        |> Distinct.byId


{-| Strength is about its exercise and its load, and a substitute would lose both.
-}
versions : { library | exercises : List Exercise, blocks : List Block } -> Filter -> Block -> List Block
versions library filter block =
    (if block.kind == Main Metcon then
        WithSubstitutes.versions library filter.equipment block

     else
        [ block ]
    )
        |> List.filter (Filter.fitsBlock filter)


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


{-| Its id says which blocks it has, so that `find` can put it together again. It gets one of its own when it is saved.
-}
fromBlocks : List Block -> Maybe Workout
fromBlocks blocks =
    Workout.arrange blocks
        |> Result.toMaybe
        |> Maybe.map
            (\arranged ->
                { id = String.join separator ("" :: List.map .id blocks)
                , name = List.filter Block.isMain blocks |> List.map .name |> String.join " and "
                , blocks = arranged
                }
            )


{-| It needs neither the filter nor the day that it was composed for.
-}
find : String -> { library | exercises : List Exercise, blocks : List Block } -> Maybe Workout
find id library =
    String.split separator id
        |> List.filterMap (\blockId -> WithSubstitutes.find blockId library)
        |> fromBlocks
        |> Maybe.andThen
            (\found ->
                if found.id == id then
                    Just found

                else
                    Nothing
            )


{-| It also comes first, so that a composed workout never has the id of another. The server allows it in no id,
and leaves it as it is in an address, unlike a plus.
-}
separator : String
separator =
    "_"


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
