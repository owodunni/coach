module Workouts.Remix exposing (Edit, Outcome(..), addBlock, apply, changeExercises, recommendedAgain, removeBlock, set, twin, withoutChangesToOtherOptions)

import Distinct
import Exercises.Exercise exposing (Exercise)
import Id exposing (BlockId, WorkoutId)
import NonEmpty exposing (NonEmpty)
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block exposing (Block)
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
    edit (NonEmpty.toList workout.blocks |> removeAt removed)
        (\number ->
            if number == removed then
                Nothing

            else if number < removed then
                Just number

            else
                Just (number - 1)
        )
        workout


removeAt : Int -> List a -> List a
removeAt number items =
    List.take number items ++ List.drop (number + 1) items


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
                    | id =
                        if workout.remix == Nothing then
                            newId

                        else
                            WarmedUp.idWithout workout.id
                    , name =
                        List.foldl nameWithout original.name (namesBesides after original.blocks)
                            |> nameWithChanges changes
                            |> nameWithBlocks (namesBesides original.blocks after)
                    , blocks = blocks
                    , remix = Just { original = original, changes = changes }
                }
        in
        if List.isEmpty changes && not (Workout.hasOtherBlocks edited) && findWorkout original.id /= Nothing then
            BackTo { original = original.id }

        else
            Saved edited


{-| Adding the warm-up again that Coach recommended leads back to that workout, and is not a change of yours.
-}
recommendedAgain : List Workout -> Edit -> Workout -> Maybe Workout
recommendedAgain recommendations { blocks, changes } workout =
    recommendations
        |> List.filter (\recommended -> recommended.name == workout.name && recommended.blocks == blocks && Workout.changes recommended == changes)
        |> List.head


{-| A workout can have the same block twice.
-}
namesBesides : List { a | id : BlockId } -> List { b | id : BlockId, name : String } -> List String
namesBesides others blocks =
    List.foldl (\{ id } left -> removeAt (Workout.numberOfFirst (\block -> block.id == id) left) left) blocks others
        |> List.map .name


{-| A composed workout is named after its main blocks.
-}
nameWithout : String -> String -> String
nameWithout removed name =
    if String.startsWith (removed ++ " and ") name then
        String.dropLeft (String.length removed + 5) name

    else if String.endsWith (" and " ++ removed) name then
        String.dropRight (String.length removed + 5) name

    else
        name ++ " without " ++ removed


nameWithBlocks : List String -> String -> String
nameWithBlocks added name =
    if List.length added > 2 then
        name ++ " + " ++ String.fromInt (List.length added) ++ " blocks"

    else
        String.join " + " (name :: added)


nameWithChanges : Changes -> String -> String
nameWithChanges changed name =
    let
        joint : String
        joint =
            if String.contains " with " name then
                ", "

            else
                " with "
    in
    case List.map (Tuple.second >> describe) changed |> Distinct.by identity |> List.reverse of
        [] ->
            name

        [ only ] ->
            name ++ joint ++ only

        final :: others ->
            name ++ joint ++ String.join ", " (List.reverse others) ++ " and " ++ final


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


{-| So that making the same change again does not fill your list.
-}
twin : List Workout -> Workout -> Maybe Workout
twin workouts workout =
    workouts
        |> List.filter (\other -> workout.remix /= Nothing && other.id /= workout.id && { other | id = workout.id } == workout)
        |> List.head
