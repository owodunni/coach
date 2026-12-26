module Workouts.Remix exposing (Changes, Outcome(..), apply, changes, clearOptions, set, twin)

{-| A workout with your changes, saved as one of your own. It exists for as long as it differs from its original.
-}

import Distinct
import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Workouts.Attempt exposing (Change(..))
import Workouts.Set as Set
import Workouts.Workout exposing (Workout)


type alias Changes =
    List ( Int, ( Exercise, Change ) )


type Outcome
    = Unchanged
    | Saved Workout
    | BackTo { original : String }


changes : Workout -> Changes
changes { remix } =
    remix |> Maybe.map .changes |> Maybe.withDefault []


isFor : Int -> Exercise -> ( Int, ( Exercise, Change ) ) -> Bool
isFor number exercise ( block, ( changed, _ ) ) =
    block == number && changed.id == exercise.id


{-| Choosing something else for the same exercise keeps its place, and with it the name of the remix.
-}
set : Int -> Exercise -> Maybe Change -> Changes -> Changes
set number exercise chosen before =
    case chosen of
        Just change ->
            if List.any (isFor number exercise) before then
                List.map
                    (\each ->
                        if isFor number exercise each then
                            ( number, ( exercise, change ) )

                        else
                            each
                    )
                    before

            else
                before ++ [ ( number, ( exercise, change ) ) ]

        Nothing ->
            List.filter (isFor number exercise >> not) before


{-| A change to an option goes when you pick another.
-}
clearOptions : Int -> NonEmpty Exercise -> Maybe Exercise -> Changes -> Changes
clearOptions number options picked before =
    NonEmpty.toList options
        |> List.filter (Just >> (/=) picked)
        |> List.foldl (\option -> set number option Nothing) before


apply : { newId : String, findWorkout : String -> Maybe Workout } -> Changes -> Workout -> Outcome
apply { newId, findWorkout } changed workout =
    if changed == changes workout then
        Unchanged

    else
        let
            ( id, original ) =
                case workout.remix of
                    Just remix ->
                        ( workout.id, remix.original )

                    Nothing ->
                        ( newId, { id = workout.id, name = workout.name } )
        in
        if List.isEmpty changed && findWorkout original.id /= Nothing then
            BackTo { original = original.id }

        else
            Saved { workout | id = id, name = nameWith changed original.name, remix = Just { original = original, changes = changed } }


{-| Such as “Cindy with ring rows and air squats to a bench or plyo box”.
-}
nameWith : Changes -> String -> String
nameWith changed name =
    name
        ++ listed
            (if String.contains " with " name then
                ", "

             else
                " with "
            )
            (List.map (Tuple.second >> describe) changed |> Distinct.by identity)


listed : String -> List String -> String
listed preposition words =
    case List.reverse words of
        [] ->
            ""

        [ only ] ->
            preposition ++ only

        final :: others ->
            preposition ++ String.join ", " (List.reverse others) ++ " and " ++ final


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


{-| Another remix that is the same, so that making the same change again does not fill your list.
-}
twin : List Workout -> Workout -> Maybe Workout
twin workouts workout =
    if workout.remix == Nothing then
        Nothing

    else
        workouts
            |> List.filter (\other -> other.id /= workout.id && { other | id = workout.id } == workout)
            |> List.head
