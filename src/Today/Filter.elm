module Today.Filter exposing (Filter, TimeLimit(..), init, matches, toggleEquipment, workoutOfTheDay)

import Exercises.Equipment exposing (Equipment)
import Timer.Format as Format
import Today.Day as Day exposing (Day)
import Workouts.Library exposing (Entry)
import Workouts.Workout as Workout exposing (Company(..), Workout)


type alias Filter =
    { time : TimeLimit
    , equipment : List Equipment
    , company : Company
    }


type TimeLimit
    = AnyTime
    | Minutes Int


init : Filter
init =
    { time = AnyTime, equipment = [], company = Solo }


toggleEquipment : Equipment -> Filter -> Filter
toggleEquipment item filter =
    if List.member item filter.equipment then
        { filter | equipment = List.filter ((/=) item) filter.equipment }

    else
        { filter | equipment = item :: filter.equipment }


matches : Filter -> Workout -> Bool
matches filter workout =
    fitsIn filter.time workout
        && (workout.company == filter.company)
        && List.all (\item -> List.member item filter.equipment) (Workout.equipment workout)


fitsIn : TimeLimit -> Workout -> Bool
fitsIn limit workout =
    case limit of
        AnyTime ->
            True

        Minutes minutes ->
            Format.totalSeconds workout.format <= minutes * 60


{-| The same all day for the same filter, and the next one tomorrow.
-}
workoutOfTheDay : Day -> Filter -> List Entry -> Maybe Entry
workoutOfTheDay day filter entries =
    let
        fitting : List Entry
        fitting =
            List.filter (.workout >> matches filter) entries
    in
    fitting
        |> List.drop (modBy (max 1 (List.length fitting)) (Day.toInt day))
        |> List.head
