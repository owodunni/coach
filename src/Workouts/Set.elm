module Workouts.Set exposing (Load(..), Set, Target(..), amount, doing, lifting, name, reps, withNote)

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


{-| The targets and loads of the same exercise, round by round: "21-15-9 at 43/30 kg".
-}
amount : List Set -> String
amount sets =
    [ sets |> List.map (.target >> targetName) |> inTurn
    , sets |> List.filterMap .load |> List.map loadName |> inTurn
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


loadName : Load -> String
loadName load =
    case load of
        Kilograms { men, women } ->
            "at " ++ String.fromInt men ++ "/" ++ String.fromInt women ++ " kg"

        Heavy ->
            "heavy"
