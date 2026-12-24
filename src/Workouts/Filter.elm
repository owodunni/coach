module Workouts.Filter exposing (Filter, TimeLimit(..), choiceCount, companyName, describe, init, matches, timeName, toggleEquipment)

import Exercises.Equipment as Equipment exposing (Equipment)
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
            Workout.totalSeconds workout <= minutes * 60


{-| How many choices differ from what a filter starts out with.
-}
choiceCount : Filter -> Int
choiceCount { time, equipment, company } =
    List.length equipment
        + List.length (List.filter identity [ time /= init.time, company /= init.company ])


describe : Filter -> String
describe filter =
    String.join " · "
        [ timeName filter.time
        , case filter.equipment of
            [] ->
                "No equipment"

            chosen ->
                Equipment.all
                    |> List.filter (\item -> List.member item chosen)
                    |> List.map Equipment.name
                    |> String.join ", "
        , companyName filter.company
        ]


timeName : TimeLimit -> String
timeName time =
    case time of
        AnyTime ->
            "Any time"

        Minutes minutes ->
            String.fromInt minutes ++ " min"


companyName : Company -> String
companyName company =
    case company of
        Solo ->
            "Just me"

        WithPartner ->
            "With a partner"
