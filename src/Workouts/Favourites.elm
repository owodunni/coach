module Workouts.Favourites exposing (Favourites, fromIds, has, ids, isNeededFor, none, toggle)

import Distinct
import Id exposing (EquipmentId)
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


isNeededFor : Workout -> Favourites -> Bool
isNeededFor workout favourites =
    Workout.equipment workout |> List.any (\{ id } -> has id favourites)
