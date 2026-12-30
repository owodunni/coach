module Workouts.Favourites exposing (Favourites, fromIds, has, ids, isNeededFor, none, toggle, withExercises)

import Distinct
import Exercises.Exercise exposing (Exercise)
import Id exposing (EquipmentId, ExerciseId)
import NonEmpty
import Timer.Format as Format
import Workouts.Block exposing (Kind(..))
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Workout as Workout exposing (Workout)


type Favourites
    = Favourites { equipment : List EquipmentId, exercises : List ExerciseId }


none : Favourites
none =
    fromIds []


fromIds : List EquipmentId -> Favourites
fromIds equipment =
    Favourites { equipment = equipment, exercises = [] }


withExercises : List ExerciseId -> Favourites -> Favourites
withExercises exercises (Favourites favourites) =
    Favourites { favourites | exercises = exercises }


ids : Favourites -> List EquipmentId
ids (Favourites { equipment }) =
    equipment


has : EquipmentId -> Favourites -> Bool
has id =
    ids >> List.member id


toggle : EquipmentId -> Favourites -> Favourites
toggle id (Favourites favourites) =
    Favourites { favourites | equipment = Distinct.toggle id favourites.equipment }


{-| Not for the warm-up: Coach adds one to nearly every workout.
-}
isNeededFor : Workout -> Favourites -> Bool
isNeededFor workout (Favourites favourites) =
    let
        prescriptions : List Prescription
        prescriptions =
            Workout.blocksToDo workout |> NonEmpty.toList |> List.filter (.kind >> (/=) WarmUp) |> List.map .prescription

        exercises : List Exercise
        exercises =
            List.concatMap Prescription.exercises prescriptions
    in
    List.any (\{ id } -> List.member id favourites.exercises) exercises
        || List.any (\{ id } -> List.member id favourites.equipment)
            (List.concatMap (.format >> Format.equipment) prescriptions ++ List.concatMap .equipment exercises)
