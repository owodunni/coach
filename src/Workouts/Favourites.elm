module Workouts.Favourites exposing (Favourites, first, fromIds, has, ids, moreOften, none, toggle)

{-| The equipment you like most. Whether you have it now is for the filter.
-}

import Workouts.Workout as Workout exposing (Workout)


{-| The ids of equipment.
-}
type Favourites
    = Favourites (List String)


none : Favourites
none =
    Favourites []


fromIds : List String -> Favourites
fromIds =
    Favourites


ids : Favourites -> List String
ids (Favourites favourites) =
    favourites


has : String -> Favourites -> Bool
has id (Favourites favourites) =
    List.member id favourites


toggle : String -> Favourites -> Favourites
toggle id (Favourites favourites) =
    if List.member id favourites then
        Favourites (List.filter ((/=) id) favourites)

    else
        Favourites (favourites ++ [ id ])


split : Favourites -> List Workout -> ( List Workout, List Workout )
split favourites =
    List.partition (Workout.equipment >> List.any (\{ id } -> has id favourites))


{-| For going round and round: what needs a favourite is there twice, and the others once. No workout
comes right after itself, so with fewer than two others there is no room for a second time.
-}
moreOften : Favourites -> List Workout -> List Workout
moreOften favourites workouts =
    case split favourites workouts of
        ( [], _ ) ->
            workouts

        ( liked, others ) ->
            case List.length others // 2 of
                0 ->
                    liked ++ others

                half ->
                    List.concat [ liked, List.take half others, liked, List.drop half others ]


{-| What needs a favourite comes before the others.
-}
first : Favourites -> List Workout -> List Workout
first favourites workouts =
    let
        ( liked, others ) =
            split favourites workouts
    in
    liked ++ others
