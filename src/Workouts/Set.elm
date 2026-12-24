module Workouts.Set exposing (Load(..), Set, Target(..), differOnlyInReps, doing, isWeighed, lifting, loadName, name, reps, targetName, weight, withNote)

import Exercises.Exercise exposing (Exercise)


type alias Set =
    { target : Target
    , load : Maybe Load
    , exercise : Exercise
    , note : Maybe String
    }


type Target
    = Reps Int
    | Meters Int
    | Calories Int
    | Seconds Int
    | AsManyAsYouCan


type Load
    = Kilograms { men : Int, women : Int }
    | Heavy


doing : Target -> Exercise -> Set
doing target exercise =
    { target = target, load = Nothing, exercise = exercise, note = Nothing }


reps : Int -> Exercise -> Set
reps count =
    doing (Reps count)


lifting : Load -> Set -> Set
lifting load set =
    { set | load = Just load }


withNote : String -> Set -> Set
withNote note set =
    { set | note = Just note }


name : { any | exercise : Exercise, note : Maybe String } -> String
name { exercise, note } =
    exercise.name :: List.filterMap identity [ note ] |> String.join ", "


isWeighed : Set -> Bool
isWeighed { load } =
    case load of
        Just (Kilograms _) ->
            True

        _ ->
            False


differOnlyInReps : Set -> Set -> Bool
differOnlyInReps one other =
    (one.exercise.id == other.exercise.id)
        && (one.load == other.load)
        && (one.note == other.note)
        && (one.target == other.target || (isReps one.target && isReps other.target))


isReps : Target -> Bool
isReps target =
    case target of
        Reps _ ->
            True

        _ ->
            False


targetName : Target -> String
targetName target =
    case target of
        Reps count ->
            String.fromInt count

        Meters distance ->
            String.fromInt distance ++ " m"

        Calories count ->
            String.fromInt count ++ " cal"

        Seconds seconds ->
            String.fromInt seconds ++ " s"

        AsManyAsYouCan ->
            "Max"


loadName : Load -> String
loadName load =
    weight load |> Maybe.map (\kilograms -> kilograms ++ " kg") |> Maybe.withDefault "heavy"


weight : Load -> Maybe String
weight load =
    case load of
        Kilograms { men, women } ->
            Just (String.fromInt men ++ "/" ++ String.fromInt women)

        Heavy ->
            Nothing
