module Workouts.Listed exposing (Listed, fitting, from, matches)

import ById exposing (ById)
import Exercises.Exercise exposing (Exercise)
import Id exposing (ExerciseId)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.MadePossible as MadePossible
import Workouts.Workout as Workout exposing (Workout)


{-| Where a search looks is put together once, as you search again with every letter.
-}
type alias Listed =
    { workout : Workout, searched : String }


from : Workout -> Listed
from workout =
    { workout = workout
    , searched = workout.name :: Workout.describeWithNeeds workout :: List.map .name (Workout.exercises workout) |> String.join "\n" |> String.toLower
    }


{-| What fits only with substitutes for the equipment you lack comes with them.
-}
fitting : { filter : Filter, avoided : List ExerciseId, exercises : List Exercise } -> List Listed -> List Listed
fitting { filter, avoided, exercises } =
    let
        exercisesById : ById Id.Exercise Exercise
        exercisesById =
            ById.from exercises

        withSubstitutes : Workout -> Maybe Workout
        withSubstitutes =
            MadePossible.withSubstitutes (\id -> ById.get id exercisesById)
                { exercises = { equipment = filter.equipment, avoided = [] }
                , substitutes = { equipment = filter.equipment, avoided = avoided }
                , avoidedBlocks = []
                }

        toFit : Listed -> Maybe Listed
        toFit listed =
            withSubstitutes listed.workout
                |> Maybe.map
                    (\workout ->
                        if workout.id == listed.workout.id then
                            listed

                        else
                            from workout
                    )
    in
    List.filter (.workout >> Filter.matchesBesidesEquipment filter) >> List.filterMap toFit


matches : String -> List Listed -> List Listed
matches search =
    let
        wanted : String
        wanted =
            search |> String.trim |> String.toLower
    in
    if wanted == "" then
        identity

    else
        List.filter (.searched >> String.contains wanted)
