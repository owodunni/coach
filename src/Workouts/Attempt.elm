module Workouts.Attempt exposing (Attempt, Change(..), changeName, options, rating, start)

import Exercises.Exercise as Exercise exposing (Exercise)
import Workouts.Block exposing (Block)
import Workouts.Prescription as Prescription
import Workouts.Set exposing (Load(..), Set)


{-| A block as the athlete does it. The changes are already made in its sets.
-}
type alias Attempt =
    { block : Block
    , changes : List Change
    }


type Change
    = Scale String
    | SubstituteWith Exercise


{-| Changes the exercises for which the athlete has chosen something.
-}
start : (Exercise -> Maybe Change) -> Block -> Attempt
start chosen block =
    { block = { block | prescription = Prescription.mapSets (\set -> chosen set.exercise |> Maybe.map (change set) |> Maybe.withDefault set) block.prescription }
    , changes =
        options block |> List.map Tuple.first |> List.filterMap chosen
    }


change : Set -> Change -> Set
change set chosen =
    case chosen of
        Scale how ->
            { set | note = [ set.note, Just how ] |> List.filterMap identity |> String.join ", " |> Just }

        SubstituteWith exercise ->
            -- A load for one exercise says nothing about another.
            { set | exercise = exercise, load = Nothing }


{-| Every exercise in the block that can be changed, and how.
-}
options : Block -> List ( Exercise, List Change )
options block =
    Prescription.allSets block.prescription
        |> List.foldl
            (\set found ->
                if List.any (\( exercise, _ ) -> exercise.id == set.exercise.id) found then
                    found

                else
                    found ++ [ ( set.exercise, changesFor set ) ]
            )
            []
        |> List.filter (\( _, changes ) -> not (List.isEmpty changes))


changesFor : Set -> List Change
changesFor { load, exercise } =
    List.concat
        [ case load of
            Just (Kilograms _) ->
                [ Scale "lighter" ]

            _ ->
                []
        , List.map Scale exercise.scalings
        , List.map SubstituteWith (Exercise.substitutes exercise)
        ]


changeName : Change -> String
changeName chosen =
    case chosen of
        Scale how ->
            String.toUpper (String.left 1 how) ++ String.dropLeft 1 how

        SubstituteWith exercise ->
            exercise.name


rating : Attempt -> String
rating { changes } =
    if List.isEmpty changes then
        "Rx"

    else
        "Scaled"
