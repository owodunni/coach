module Workouts.Remix exposing (Outcome(..), apply, set, twin, withoutChangesToOtherOptions)

import Distinct
import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Workouts.Attempt exposing (Change(..))
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Changes, Workout)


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


apply : { newId : String, findWorkout : String -> Maybe Workout } -> Changes -> Workout -> Outcome
apply { newId, findWorkout } changed workout =
    if changed == Workout.changes workout then
        Unchanged

    else
        let
            original : { id : String, name : String }
            original =
                Workout.original workout
        in
        if List.isEmpty changed && findWorkout original.id /= Nothing then
            BackTo { original = original.id }

        else
            Saved
                { workout
                    | id =
                        if workout.remix == Nothing then
                            newId

                        else
                            workout.id
                    , name = nameWith changed original.name
                    , remix = Just { original = original, changes = changed }
                }


nameWith : Changes -> String -> String
nameWith changed name =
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
