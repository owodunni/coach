module Workouts.Favourites exposing (Favourites, fromIds, has, ids, isNeededFor, none, toggle, withChosen)

import Distinct
import Exercises.Exercise exposing (Exercise)
import Id exposing (EquipmentId)
import NonEmpty
import Preferences.Preference as Preference exposing (Chosen)
import Timer.Format as Format
import Workouts.Block exposing (Kind(..))
import Workouts.BlockId as BlockId
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


type Favourites
    = Favourites { equipment : List EquipmentId, chosen : Chosen }


none : Favourites
none =
    fromIds []


fromIds : List EquipmentId -> Favourites
fromIds equipment =
    Favourites { equipment = equipment, chosen = Preference.nothing }


withChosen : Chosen -> Favourites -> Favourites
withChosen chosen (Favourites favourites) =
    Favourites { favourites | chosen = chosen }


ids : Favourites -> List EquipmentId
ids (Favourites { equipment }) =
    equipment


has : EquipmentId -> Favourites -> Bool
has id =
    ids >> List.member id


toggle : EquipmentId -> Favourites -> Favourites
toggle id (Favourites favourites) =
    Favourites { favourites | equipment = Distinct.toggle id favourites.equipment }


{-| What is in the warm-up does not count, as Coach adds one to nearly every workout. The warm-up itself does.
-}
isNeededFor : Workout -> Favourites -> Bool
isNeededFor workout favourites =
    favourites /= none && needsOneOf favourites workout


needsOneOf : Favourites -> Workout -> Bool
needsOneOf (Favourites { equipment, chosen }) workout =
    let
        prescriptions : List Prescription
        prescriptions =
            Workout.blocksToDo workout |> NonEmpty.toList |> List.filter (.kind >> (/=) WarmUp) |> List.map .prescription

        exercises : List Exercise
        exercises =
            List.concatMap Prescription.exercises prescriptions
    in
    isAmong chosen.workouts (WorkoutId.asSaved workout.id)
        || List.any (.id >> BlockId.withoutSubstitutes >> isAmong chosen.blocks) (NonEmpty.toList workout.blocks)
        || List.any (.id >> isAmong chosen.exercises) exercises
        || List.any (.id >> isAmong equipment)
            (List.concatMap (.format >> Format.equipment) prescriptions ++ List.concatMap .equipment exercises)


isAmong : List a -> a -> Bool
isAmong items item =
    List.member item items
