module Library.Replacing exposing (Outcome(..), Replacing, inRoute, mergeTwin, only, replacements, save)

{-| When you change a workout, a remix takes its place, or its original again. Wherever the workout was, there is the
other now.
-}

import Distinct
import Id exposing (WorkoutId)
import Library.Collection as Collection exposing (Collection)
import Library.Own as Own exposing (Own)
import Route exposing (Route)
import Workouts.Remix as Remix
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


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
            replaceWith original (Own.removeWorkout (WorkoutId.asSaved workout.id) own)


{-| Changing your remix with what Coach put in it changes that remix too. Without a warm-up of Coach, each block there is one
place earlier.
-}
replacements : Workout -> Remix.Edit -> WorkoutId -> List Replacing
replacements workout { renumber } to =
    let
        inSaved : Int -> Maybe Int
        inSaved number =
            if WarmedUp.idWithout workout.id == workout.id then
                renumber number

            else
                renumber (number + 1)
    in
    [ Workout.yourRemix workout
        |> Maybe.map (\saved -> { from = saved, to = to, renumber = inSaved })
    , Just { from = workout.id, to = to, renumber = renumber }
    ]
        |> List.filterMap identity
        |> Distinct.by .from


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
    case Route.item route of
        Just (Route.AWorkout id) ->
            if id == from then
                Route.Workout to

            else
                route

        Just (Route.AnExerciseIn place) ->
            if place.workout == from then
                renumber place.blockNumber
                    |> Maybe.map (\number -> Route.WorkoutExercise { place | workout = to, blockNumber = number })
                    |> Maybe.withDefault (Route.Workout to)

            else
                route

        Just (Route.ABlock _) ->
            route

        Just (Route.AnExercise _) ->
            route

        Nothing ->
            route
