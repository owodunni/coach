module Workouts.Set exposing (Amounts, Load(..), Set, Target(..), differOnlyInReps, doing, forEveryone, isWeighed, lifting, loadName, name, reps, targetName, withNote)

import Exercises.Exercise exposing (Exercise)


type alias Set =
    { target : Target
    , load : Maybe Load
    , exercise : Exercise
    , note : Maybe String
    }


type Target
    = Reps Int
    | Meters Amounts
    | Calories Amounts
    | Seconds Int
    | AsManyAsYouCan


type alias Amounts =
    { men : Int, women : Int }


type Load
    = Kilograms { men : Float, women : Float }
    | Heavy


forEveryone : Int -> Amounts
forEveryone amount =
    { men = amount, women = amount }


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
            amountsName distance ++ " m"

        Calories count ->
            amountsName count ++ " cal"

        Seconds seconds ->
            String.fromInt seconds ++ " s"

        AsManyAsYouCan ->
            "Max"


amountsName : Amounts -> String
amountsName { men, women } =
    if men == women then
        String.fromInt men

    else
        String.fromInt men ++ "/" ++ String.fromInt women


loadName : Load -> String
loadName load =
    case load of
        Kilograms { men, women } ->
            String.fromFloat men ++ "/" ++ String.fromFloat women ++ " kg"

        Heavy ->
            "heavy"
