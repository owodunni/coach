module Workouts.Favourites exposing (Favourites, fromIds, has, ids, isNeededFor, none, toggle)

import Distinct
import Id exposing (EquipmentId)
import NonEmpty
import Timer.Format as Format
import Workouts.Block exposing (Kind(..))
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Workout as Workout exposing (Workout)


type Favourites
    = Favourites (List EquipmentId)


none : Favourites
none =
    Favourites []


fromIds : List EquipmentId -> Favourites
fromIds =
    Favourites


ids : Favourites -> List EquipmentId
ids (Favourites favourites) =
    favourites


has : EquipmentId -> Favourites -> Bool
has id (Favourites favourites) =
    List.member id favourites


toggle : EquipmentId -> Favourites -> Favourites
toggle id (Favourites favourites) =
    Favourites (Distinct.toggle id favourites)


{-| Not for the warm-up: Coach adds one to nearly every workout.
-}
isNeededFor : Workout -> Favourites -> Bool
isNeededFor workout favourites =
    let
        prescriptions : List Prescription
        prescriptions =
            Workout.blocksToDo workout |> NonEmpty.toList |> List.filter (.kind >> (/=) WarmUp) |> List.map .prescription
    in
    List.concatMap (.format >> Format.equipment) prescriptions
        ++ List.concatMap .equipment (List.concatMap Prescription.exercises prescriptions)
        |> List.any (\{ id } -> has id favourites)
