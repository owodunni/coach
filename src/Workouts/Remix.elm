module Workouts.Remix exposing (Edit, Outcome(..), addBlock, apply, changeExercises, nameOf, recommendedAgain, removeBlock, set, twin, withoutChangesToOtherOptions)

import Distinct
import Exercises.Exercise exposing (Exercise)
import Id exposing (BlockId, WorkoutId)
import List.Extra as List
import NonEmpty exposing (NonEmpty)
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block)
import Workouts.NameAfterChanges as NameAfterChanges
import Workouts.Set as Set
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Changes, Original, Workout)


type Outcome
    = Unchanged
    | Saved Workout
    | BackTo { original : WorkoutId }


isFor : Int -> Exercise -> ( Int, ( Exercise, Change ) ) -> Bool
isFor number exercise ( block, ( changed, _ ) ) =
    block == number && changed.id == exercise.id


{-| Choosing something else for the same exercise keeps its place, and with it the name of the remix.
-}
set : Int -> Exercise -> Maybe Change -> Changes -> Changes
set number exercise chosen before =
    let
        item : Maybe ( Int, ( Exercise, Change ) )
        item =
            chosen |> Maybe.map (\change -> ( number, ( exercise, change ) ))
    in
    if List.any (isFor number exercise) before then
        List.filterMap
            (\each ->
                if isFor number exercise each then
                    item

                else
                    Just each
            )
            before

    else
        before ++ List.filterMap identity [ item ]


withoutChangesToOtherOptions : Int -> NonEmpty Exercise -> Maybe Exercise -> Changes -> Changes
withoutChangesToOtherOptions number options picked before =
    NonEmpty.toList options
        |> List.filter (Just >> (/=) picked)
        |> List.foldl (\option -> set number option Nothing) before


{-| A block has no number any more when it is gone.
-}
type alias Edit =
    { blocks : NonEmpty Block, changes : Changes, renumber : Int -> Maybe Int }


changeExercises : Changes -> Workout -> Edit
changeExercises changes { blocks } =
    { blocks = blocks, changes = changes, renumber = Just }


addBlock : Block -> Workout -> Maybe Edit
addBlock block workout =
    let
        before : List Block
        before =
            NonEmpty.toList workout.blocks

        place : Int
        place =
            Workout.placeFor block before
    in
    edit (Workout.insert block before)
        (\number ->
            if number < place then
                Just number

            else
                Just (number + 1)
        )
        workout


removeBlock : Int -> Workout -> Maybe Edit
removeBlock removed workout =
    edit (NonEmpty.toList workout.blocks |> List.removeAt removed)
        (\number ->
            if number == removed then
                Nothing

            else if number < removed then
                Just number

            else
                Just (number - 1)
        )
        workout


edit : List Block -> (Int -> Maybe Int) -> Workout -> Maybe Edit
edit blocks renumber workout =
    Workout.arrange blocks
        |> Result.toMaybe
        |> Maybe.map
            (\arranged ->
                { blocks = arranged
                , changes = Workout.changes workout |> List.filterMap (\( number, change ) -> renumber number |> Maybe.map (\moved -> ( moved, change )))
                , renumber = renumber
                }
            )


apply : { newId : WorkoutId, findWorkout : WorkoutId -> Maybe Workout } -> Edit -> Workout -> Outcome
apply { newId, findWorkout } { blocks, changes } workout =
    if changes == Workout.changes workout && blocks == workout.blocks then
        Unchanged

    else
        let
            after : List Block
            after =
                NonEmpty.toList blocks

            original : Original
            original =
                Workout.original workout |> WarmedUp.without { before = NonEmpty.toList workout.blocks, after = after }

            edited : Workout
            edited =
                { workout
                    | id = Workout.yourRemix workout |> Maybe.withDefault newId
                    , name = nameOf original changes after
                    , blocks = blocks
                    , remix = Just { original = original, changes = changes }
                }
        in
        if List.isEmpty changes && not (Workout.hasOtherBlocks edited) && findWorkout original.id /= Nothing then
            BackTo { original = original.id }

        else
            Saved edited


nameOf : Original -> Changes -> List Block -> String
nameOf original changes blocks =
    let
        numbered : List ( Int, Block )
        numbered =
            List.indexedMap Tuple.pair blocks

        added : List ( Int, Block )
        added =
            besides (Tuple.second >> .id) original.blocks numbered

        mainKept : List ( Int, Block )
        mainKept =
            List.filter (\each -> Block.isMain (Tuple.second each) && not (List.member each added)) numbered

        ( name, removed ) =
            besides .id blocks original.blocks |> List.map .name |> List.foldl leaveOut ( original.name, [] )

        renamed : Renamed
        renamed =
            rename name (List.filter (isInAll mainKept changes) changes)

        addedNames : List Renamed
        addedNames =
            if List.length added > 2 then
                [ { name = String.fromInt (List.length added) ++ " blocks", inName = [] } ]

            else
                List.map (\( number, block ) -> rename block.name (List.filter (Tuple.first >> (==) number) changes)) added

        isInName : ( Int, ( Exercise, Change ) ) -> Bool
        isInName (( _, change ) as each) =
            List.any (Tuple.second >> (==) change) renamed.inName || List.any (.inName >> List.member each) addedNames

        others : List String
        others =
            List.filter (isInName >> not) changes |> List.map (Tuple.second >> describe) |> Distinct.by identity
    in
    NameAfterChanges.with others (String.join " without " (renamed.name :: removed))
        :: List.map .name addedNames
        |> String.join " + "


type alias Renamed =
    { name : String, inName : Changes }


rename : String -> Changes -> Renamed
rename before changes =
    let
        { name, inName } =
            changes
                |> List.filterMap
                    (\(( _, ( exercise, how ) ) as change) ->
                        Attempt.substituteIn how |> Maybe.map (\substitute -> { exercise = exercise, substitute = substitute, change = change })
                    )
                |> NameAfterChanges.replaceIn before
    in
    { name = name, inName = List.map .change inName }


{-| When another block still has the exercise as prescribed, its name has to stay.
-}
isInAll : List ( Int, Block ) -> Changes -> ( Int, ( Exercise, Change ) ) -> Bool
isInAll blocks changes ( _, ( exercise, change ) ) =
    List.filter (Tuple.second >> Block.uses exercise.id) blocks
        |> List.all (\( number, _ ) -> List.member ( number, ( exercise, change ) ) changes)


{-| Adding the warm-up again that Coach recommended leads back to that workout, and is not a change of yours.
-}
recommendedAgain : List Workout -> Edit -> Workout -> Maybe Workout
recommendedAgain recommendations { blocks, changes } workout =
    recommendations
        |> List.find (\recommended -> recommended.name == workout.name && recommended.blocks == blocks && Workout.changes recommended == changes)


{-| A workout can have the same block twice.
-}
besides : (item -> BlockId) -> List { other | id : BlockId } -> List item -> List item
besides toId others items =
    List.foldl (\{ id } left -> List.removeAt (List.numberOfFirst (toId >> (==) id) left) left) items others


{-| A composed workout is named after its main blocks. The others that were removed are not in its name.
-}
leaveOut : String -> ( String, List String ) -> ( String, List String )
leaveOut removed ( name, others ) =
    if String.startsWith (removed ++ " and ") name then
        ( String.dropLeft (String.length removed + 5) name, others )

    else if String.endsWith (" and " ++ removed) name then
        ( String.dropRight (String.length removed + 5) name, others )

    else
        ( name, others ++ [ removed ] )


describe : ( Exercise, Change ) -> String
describe ( { name }, change ) =
    case change of
        Lighter ->
            Attempt.lighter ++ " " ++ String.toLower name

        Scale how ->
            String.toLower name ++ " " ++ how

        ScaleTo ( target, _ ) ->
            if Set.isReps target then
                "fewer " ++ String.toLower name

            else
                "less " ++ String.toLower name

        SubstituteWith _ substitute ->
            String.toLower substitute.name


{-| So that making the same change again does not fill your list. One that was saved long ago can have another name than it
would get now.
-}
twin : List Workout -> Workout -> Maybe Workout
twin workouts workout =
    workouts
        |> List.find (\other -> workout.remix /= Nothing && other.id /= workout.id && { other | id = workout.id, name = workout.name } == workout)
