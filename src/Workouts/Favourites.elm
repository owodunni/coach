module Workouts.Favourites exposing (Favourites, fromIds, has, ids, moreOften, none, toggle)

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


{-| For going round and round: what needs a favourite is there twice, and the others once. No workout
comes right after itself, so with fewer than two others there is no room for a second time.
-}
moreOften : Favourites -> List Workout -> List Workout
moreOften favourites workouts =
    let
        ( withFavourite, others ) =
            List.partition (Workout.equipment >> List.any (\{ id } -> has id favourites)) workouts

        half : Int
        half =
            List.length others // 2
    in
    if half == 0 then
        withFavourite ++ others

    else
        List.concat [ withFavourite, List.take half others, withFavourite, List.drop half others ]
