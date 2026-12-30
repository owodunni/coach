module Workouts.Set exposing (Amounts, Load(..), Possible, Set, Target(..), canBeDoneWith, differOnlyInReps, doing, forEveryone, hasEquipmentFor, hasOption, highestAmount, isPossible, isReps, isSmallerThan, isWeighed, lifting, loadName, name, onlyExercise, optionsName, reps, targetInWords, targetName, withNote, withOption, withSmallerTarget, withSubstitute)

import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Id exposing (EquipmentId, ExerciseId)
import NonEmpty exposing (NonEmpty)


type alias Set =
    { target : Target
    , smallerTarget : Maybe Target
    , load : Maybe Load
    , options : NonEmpty Exercise
    , note : Maybe String
    }


type Target
    = Reps Int
    | Meters Amounts
    | Calories Amounts
    | Seconds Int
    | AsManyAsYouCan


{-| What you have, and what you do not want to do.
-}
type alias Possible =
    { equipment : List EquipmentId, avoided : List ExerciseId }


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
    { target = target, smallerTarget = Nothing, load = Nothing, options = ( exercise, [] ), note = Nothing }


reps : Int -> Exercise -> Set
reps count =
    doing (Reps count)


lifting : Load -> Set -> Set
lifting load set =
    { set | load = Just load }


withOption : Exercise -> Set -> Set
withOption exercise set =
    { set | options = NonEmpty.add exercise set.options }


withNote : String -> Set -> Set
withNote note set =
    { set | note = Just note }


name : { any | options : NonEmpty Exercise, note : Maybe String } -> String
name { options, note } =
    optionsName options :: List.filterMap identity [ note ] |> String.join ", "


optionsName : NonEmpty Exercise -> String
optionsName =
    NonEmpty.toList >> List.map .name >> String.join " or "


{-| Nothing while there is still an option to pick.
-}
onlyExercise : Set -> Maybe Exercise
onlyExercise { options } =
    case options of
        ( exercise, [] ) ->
            Just exercise

        _ ->
            Nothing


hasOption : ExerciseId -> Set -> Bool
hasOption id { options } =
    NonEmpty.toList options |> List.any (\option -> option.id == id)


{-| One of its options is enough. The equipment is by its id.
-}
canBeDoneWith : List EquipmentId -> Set -> Bool
canBeDoneWith equipment { options } =
    NonEmpty.toList options |> List.any (hasEquipmentFor equipment)


hasEquipmentFor : List EquipmentId -> { needing | equipment : List Equipment } -> Bool
hasEquipmentFor equipment needing =
    List.all (\{ id } -> List.member id equipment) needing.equipment


isPossible : Possible -> Exercise -> Bool
isPossible { equipment, avoided } exercise =
    hasEquipmentFor equipment exercise && not (List.member exercise.id avoided)


isWeighed : Set -> Bool
isWeighed { load } =
    case load of
        Just (Kilograms _) ->
            True

        Just Heavy ->
            False

        Nothing ->
            False


differOnlyInReps : Set -> Set -> Bool
differOnlyInReps one other =
    (NonEmpty.map .id one.options == NonEmpty.map .id other.options)
        && (one.load == other.load)
        && (one.note == other.note)
        && (one.target == other.target || (isReps one.target && isReps other.target))


isReps : Target -> Bool
isReps target =
    case target of
        Reps _ ->
            True

        Meters _ ->
            False

        Calories _ ->
            False

        Seconds _ ->
            False

        AsManyAsYouCan ->
            False


isSmallerThan : Target -> Target -> Bool
isSmallerThan target smaller =
    case ( target, smaller ) of
        ( Reps most, Reps fewer ) ->
            fewer < most

        ( Seconds most, Seconds fewer ) ->
            fewer < most

        ( Meters most, Meters fewer ) ->
            fewer.men < most.men && fewer.women < most.women

        ( Calories most, Calories fewer ) ->
            fewer.men < most.men && fewer.women < most.women

        _ ->
            False


withSmallerTarget : Set -> Set
withSmallerTarget set =
    { set | target = Maybe.withDefault set.target set.smallerTarget }


{-| A load for one exercise says nothing about another.
-}
withSubstitute : Float -> Exercise -> Set -> Set
withSubstitute times exercise set =
    { set | options = ( exercise, [] ), target = timesAsMuch times set.target, smallerTarget = Maybe.map (timesAsMuch times) set.smallerTarget, load = Nothing }


highestAmount : Int
highestAmount =
    10000


timesAsMuch : Float -> Target -> Target
timesAsMuch times target =
    let
        multiply : Int -> Int
        multiply count =
            round (toFloat count * times) |> clamp 1 highestAmount

        multiplyBoth : Amounts -> Amounts
        multiplyBoth { men, women } =
            { men = multiply men, women = multiply women }
    in
    case target of
        Reps count ->
            Reps (multiply count)

        Meters distance ->
            Meters (multiplyBoth distance)

        Calories count ->
            Calories (multiplyBoth count)

        Seconds _ ->
            target

        AsManyAsYouCan ->
            target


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
            String.fromInt seconds ++ "s"

        AsManyAsYouCan ->
            "Max"


{-| For where no exercise follows.
-}
targetInWords : Target -> String
targetInWords target =
    if isReps target then
        targetName target ++ " reps"

    else
        targetName target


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
