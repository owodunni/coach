module Workouts.Set exposing (Load(..), Set, Target(..), amountInEachRound, differOnlyInAmount, doing, isWeighed, lifting, name, reps, targetName, weight, withNote)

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


name : Set -> String
name set =
    set.exercise.name :: List.filterMap identity [ set.note ] |> String.join ", "


isWeighed : Set -> Bool
isWeighed { load } =
    case load of
        Just (Kilograms _) ->
            True

        _ ->
            False


differOnlyInAmount : Set -> Set -> Bool
differOnlyInAmount one other =
    (name one == name other)
        && (one.load == other.load || (isWeighed one && isWeighed other))


amountInEachRound : List Set -> String
amountInEachRound sets =
    [ sets |> List.map (.target >> targetName) |> inTurn
    , sets |> List.filterMap .load |> loadsName
    ]
        |> List.filter ((/=) "")
        |> String.join " "


inTurn : List String -> String
inTurn texts =
    case texts of
        first :: others ->
            if List.all ((==) first) others then
                first

            else
                String.join "-" texts

        [] ->
            ""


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


loadsName : List Load -> String
loadsName loads =
    if List.isEmpty loads then
        ""

    else
        let
            weights : List String
            weights =
                List.filterMap weight loads
        in
        if List.isEmpty weights then
            "heavy"

        else
            "at " ++ inTurn weights ++ " kg"


weight : Load -> Maybe String
weight load =
    case load of
        Kilograms { men, women } ->
            Just (String.fromInt men ++ "/" ++ String.fromInt women)

        Heavy ->
            Nothing
