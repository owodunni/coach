module Library.Replacing exposing (Outcome(..), Replacing, inRoute, mergeTwin, only, replacements, save)

{-| When you change a workout, a remix takes its place, or its original again. Wherever the workout was, there is the
other now.
-}

import Id exposing (WorkoutId)
import Library.Collection as Collection exposing (Collection)
import Library.Own as Own exposing (Own)
import Route exposing (Route)
import Workouts.Remix as Remix
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout exposing (Workout)


{-| A block has another number in the other workout, or none when it is gone.
-}
type alias Replacing =
    { from : WorkoutId, to : WorkoutId, renumber : Int -> Maybe Int }


type Outcome
    = Unchanged
    | Replaced { own : Own, changes : List Replacing, to : WorkoutId }


only : { from : WorkoutId, to : WorkoutId } -> List Replacing
only { from, to } =
    [ { from = from, to = to, renumber = Just } ]


save : { recommendations : List Workout, collection : Collection } -> Own -> Remix.Edit -> Workout -> Outcome
save { recommendations, collection } own edit workout =
    let
        replaceWith : WorkoutId -> Own -> Outcome
        replaceWith id after =
            Replaced { own = after, changes = replacements workout edit id, to = id }
    in
    case ( Remix.recommendedAgain recommendations edit workout, Remix.apply { newId = Own.newId own, findWorkout = \id -> Collection.findWorkout id collection } edit workout ) of
        ( _, Remix.Unchanged ) ->
            Unchanged

        ( Just recommended, _ ) ->
            replaceWith recommended.id own

        ( Nothing, Remix.Saved remix ) ->
            replaceWith remix.id (Own.saveWorkout remix own)

        ( Nothing, Remix.BackTo { original } ) ->
            replaceWith original (Own.removeWorkout (WarmedUp.idWithout workout.id) own)


{-| Changing your remix with a warm-up that Coach put in front of it changes that remix too, where each block is one
place earlier.
-}
replacements : Workout -> Remix.Edit -> WorkoutId -> List Replacing
replacements workout { renumber } to =
    let
        withoutWarmUp : WorkoutId
        withoutWarmUp =
            WarmedUp.idWithout workout.id
    in
    if workout.remix /= Nothing && withoutWarmUp /= workout.id then
        [ { from = withoutWarmUp, to = to, renumber = (+) 1 >> renumber }, { from = workout.id, to = to, renumber = renumber } ]

    else
        [ { from = workout.id, to = to, renumber = renumber } ]


mergeTwin : Collection -> Own -> WorkoutId -> Outcome
mergeTwin collection own id =
    case Collection.findWorkout id collection |> Maybe.andThen (Remix.twin collection.workouts) of
        Just twin ->
            Replaced { own = Own.removeWorkout id own, changes = only { from = id, to = twin.id }, to = twin.id }

        Nothing ->
            Unchanged


inRoute : List Replacing -> Route -> Route
inRoute changes route =
    List.foldl withWorkout route changes


withWorkout : Replacing -> Route -> Route
withWorkout { from, to, renumber } route =
    case route of
        Route.Workout id ->
            if id == from then
                Route.Workout to

            else
                route

        Route.WorkoutExercise place ->
            if place.workout == from then
                renumber place.blockNumber
                    |> Maybe.map (\number -> Route.WorkoutExercise { place | workout = to, blockNumber = number })
                    |> Maybe.withDefault (Route.Workout to)

            else
                route

        Route.Today ->
            route

        Route.Workouts ->
            route

        Route.Blocks ->
            route

        Route.Block _ ->
            route

        Route.Library ->
            route

        Route.Exercise _ ->
            route

        Route.Timer ->
            route

        Route.Wiki ->
            route

        Route.Article _ ->
            route

        Route.Clock ->
            route

        Route.Settings ->
            route

        Route.Equipment ->
            route
