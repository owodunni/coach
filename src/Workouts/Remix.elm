module Workouts.Remix exposing (Edit, Outcome(..), addBlock, apply, changeExercises, removeBlock, set, twin, withoutChangesToOtherOptions)

import Distinct
import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block)
import Workouts.Set as Set
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Changes, Original, Workout)


type Outcome
    = Unchanged
    | Saved Workout
    | BackTo { original : String }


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


{-| What the workout becomes. A block can get another number, or none when it is gone.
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
            Just
                (if number < place then
                    number

                 else
                    number + 1
                )
        )
        workout


{-| Nothing when what is left is no workout.
-}
removeBlock : Int -> Workout -> Maybe Edit
removeBlock removed workout =
    let
        before : List Block
        before =
            NonEmpty.toList workout.blocks
    in
    edit (List.take removed before ++ List.drop (removed + 1) before)
        (\number ->
            case compare number removed of
                LT ->
                    Just number

                EQ ->
                    Nothing

                GT ->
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


apply : { newId : String, findWorkout : String -> Maybe Workout } -> Edit -> Workout -> Outcome
apply { newId, findWorkout } { blocks, changes } workout =
    if changes == Workout.changes workout && blocks == workout.blocks then
        Unchanged

    else
        let
            original : Original
            original =
                Workout.original workout |> WarmedUp.without { before = NonEmpty.toList workout.blocks, after = NonEmpty.toList blocks }

            edited : Workout
            edited =
                { workout
                    | id =
                        if workout.remix == Nothing then
                            newId

                        else
                            WarmedUp.idWithout workout.id
                    , name = nameWith changes (difference (NonEmpty.toList blocks) original.blocks) (difference original.blocks (NonEmpty.toList blocks)) original.name
                    , blocks = blocks
                    , remix = Just { original = original, changes = changes }
                }
        in
        if List.isEmpty changes && not (Workout.hasOtherBlocks edited) && findWorkout original.id /= Nothing then
            BackTo { original = original.id }

        else
            Saved edited


{-| The names of the first that the others do not have. A workout can have the same block twice.
-}
difference : List { a | id : String, name : String } -> List { b | id : String } -> List String
difference blocks others =
    blocks
        |> List.foldl
            (\{ id, name } ( left, names ) ->
                case List.partition (\other -> other.id == id) left of
                    ( _ :: same, different ) ->
                        ( same ++ different, names )

                    ( [], _ ) ->
                        ( left, name :: names )
            )
            ( others, [] )
        |> Tuple.second
        |> List.reverse


nameWith : Changes -> List String -> List String -> String -> String
nameWith changes added removed name =
    let
        with : List String
        with =
            added ++ List.map (Tuple.second >> describe) changes |> Distinct.by identity
    in
    [ ( " with ", with ), ( " without ", removed ) ]
        |> List.foldl
            (\( word, items ) before ->
                if List.isEmpty items then
                    before

                else if word == " with " && String.contains word before then
                    before ++ ", " ++ enumerate items

                else
                    before ++ word ++ enumerate items
            )
            name


enumerate : List String -> String
enumerate items =
    case List.reverse items of
        final :: next :: others ->
            String.join ", " (List.reverse (next :: others)) ++ " and " ++ final

        _ ->
            String.concat items


describe : ( Exercise, Change ) -> String
describe ( { name }, change ) =
    case change of
        Scale "lighter" ->
            "lighter " ++ String.toLower name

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
