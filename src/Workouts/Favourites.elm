module Workouts.Favourites exposing (Favourites, first, fromIds, has, ids, moreOften, none, toggle)

import Workouts.Workout as Workout exposing (Workout)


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


partition : Favourites -> List Workout -> ( List Workout, List Workout )
partition favourites =
    List.partition (Workout.equipment >> List.any (\{ id } -> has id favourites))


{-| For going round and round: what needs a favourite is there twice, and the others once. No workout
comes right after itself, so with fewer than two others there is no room for a second time.
-}
moreOften : Favourites -> List Workout -> List Workout
moreOften favourites workouts =
    let
        ( withFavourite, others ) =
            partition favourites workouts

        half : Int
        half =
            List.length others // 2
    in
    if half == 0 then
        withFavourite ++ others

    else
        List.concat [ withFavourite, List.take half others, withFavourite, List.drop half others ]


first : Favourites -> List Workout -> List Workout
first favourites workouts =
    let
        ( withFavourite, others ) =
            partition favourites workouts
    in
    withFavourite ++ others
