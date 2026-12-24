module Workouts.Attempt exposing (Attempt, Change(..), Rating(..), changeName, changeableExercises, prescriptionWithChanges, rating, ratingName, start)

import Exercises.Exercise as Exercise exposing (Exercise)
import Sentence
import Workouts.Block exposing (Block)
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)


type alias Attempt =
    { block : Block
    , changes : List ( Exercise, Change )
    }


type Change
    = Scale String
    | SubstituteWith Exercise


type Rating
    = Rx
    | Scaled


start : (Exercise -> Maybe Change) -> Block -> Attempt
start chosen block =
    { block = block
    , changes =
        exercises block
            |> List.filterMap (\exercise -> chosen exercise |> Maybe.map (Tuple.pair exercise))
    }


prescriptionWithChanges : Attempt -> Prescription
prescriptionWithChanges { block, changes } =
    let
        changeSet : Set -> Set
        changeSet set =
            changes
                |> List.filter (\( exercise, _ ) -> exercise.id == set.exercise.id)
                |> List.head
                |> Maybe.map (\( _, change ) -> apply change set)
                |> Maybe.withDefault set
    in
    Prescription.mapSets changeSet block.prescription


apply : Change -> Set -> Set
apply change set =
    case change of
        Scale how ->
            { set | note = [ set.note, Just how ] |> List.filterMap identity |> String.join ", " |> Just }

        SubstituteWith exercise ->
            -- A load for one exercise says nothing about another.
            { set | exercise = exercise, load = Nothing }


exercises : Block -> List Exercise
exercises { prescription } =
    Prescription.allSets prescription
        |> List.map .exercise
        |> List.foldl
            (\exercise found ->
                if List.any (\{ id } -> id == exercise.id) found then
                    found

                else
                    found ++ [ exercise ]
            )
            []


changeableExercises : Block -> List ( Exercise, List Change )
changeableExercises block =
    exercises block
        |> List.map (\exercise -> ( exercise, changesFor exercise block ))
        |> List.filter (\( _, changes ) -> not (List.isEmpty changes))


changesFor : Exercise -> Block -> List Change
changesFor exercise block =
    List.concat
        [ if Prescription.allSets block.prescription |> List.any (\set -> set.exercise.id == exercise.id && Set.isWeighed set) then
            [ Scale "lighter" ]

          else
            []
        , List.map Scale exercise.scalings
        , List.map SubstituteWith (Exercise.substitutes exercise)
        ]


changeName : Change -> String
changeName change =
    case change of
        Scale how ->
            Sentence.capitalized how

        SubstituteWith exercise ->
            exercise.name


rating : Attempt -> Rating
rating { changes } =
    if List.isEmpty changes then
        Rx

    else
        Scaled


ratingName : Rating -> String
ratingName given =
    case given of
        Rx ->
            "Rx"

        Scaled ->
            "Scaled"
