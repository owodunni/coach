module Workouts.Prescription exposing (Overview(..), Prescription, Round, Row, allSets, amountWithLoad, describeRow, mapSets, overview, overviewWith, roundRows, rowDetail, startsOver, takesSetsInTurn, timesOfSets)

import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..))
import Workouts.Set as Set exposing (Load(..), Set)


type alias Prescription =
    { format : Format
    , rounds : NonEmpty Round
    }


type alias Round =
    NonEmpty Set


type alias Row =
    { amount : String
    , load : Maybe Load
    , note : Maybe String
    , options : NonEmpty Exercise
    , insteadOf : Maybe Exercise
    }


roundRows : Int -> Prescription -> List Row
roundRows number { rounds } =
    NonEmpty.getCycling (number - 1) rounds |> NonEmpty.toList |> List.map (\set -> row identity set [ set ])


allSets : Prescription -> List Set
allSets { rounds } =
    NonEmpty.toList rounds |> List.concatMap NonEmpty.toList


mapSets : (Set -> Set) -> Prescription -> Prescription
mapSets change prescription =
    { prescription | rounds = NonEmpty.map (NonEmpty.map change) prescription.rounds }


{-| Rounds that differ only in their repetitions, a rep scheme, are written as one: 21-15-9.
-}
type Overview
    = EveryRound (List Row)
    | RoundByRound (NonEmpty (List Row))


overview : Prescription -> Overview
overview =
    overviewWith identity


{-| With every set changed, but the rounds and rows still those of the prescription.
-}
overviewWith : (Set -> Set) -> Prescription -> Overview
overviewWith change { rounds } =
    let
        ( first, others ) =
            NonEmpty.map NonEmpty.toList rounds
    in
    if List.all (sameButForReps first) others then
        first
            |> List.indexedMap (\index set -> row change set (List.filterMap (List.drop index >> List.head) (first :: others)))
            |> EveryRound

    else
        RoundByRound (NonEmpty.map (List.map (\set -> row change set [ set ])) ( first, others ))


sameButForReps : List Set -> List Set -> Bool
sameButForReps one other =
    (List.length one == List.length other)
        && List.all identity (List.map2 Set.differOnlyInReps one other)


{-| In seconds, when they fill the work of an interval, so that the clock can take you from one to the next.
-}
timesOfSets : Int -> Prescription -> Maybe (NonEmpty Int)
timesOfSets number { format, rounds } =
    case ( format, NonEmpty.getCycling (number - 1) rounds ) of
        ( Intervals { workSeconds }, ( first, second :: others ) ) ->
            let
                times : List Int
                times =
                    List.filterMap Set.seconds (first :: second :: others)
            in
            if List.length times == 2 + List.length others && List.sum times == workSeconds then
                NonEmpty.fromList times

            else
                Nothing

        _ ->
            Nothing


takesSetsInTurn : Prescription -> Bool
takesSetsInTurn prescription =
    List.range 1 (NonEmpty.length prescription.rounds)
        |> List.any (\number -> timesOfSets number prescription /= Nothing)


startsOver : Prescription -> Bool
startsOver { format, rounds } =
    case rounds of
        ( _, [] ) ->
            False

        ( _, others ) ->
            Format.fixedRoundCount format /= Just (1 + List.length others)


row : (Set -> Set) -> Set -> List Set -> Row
row change set inEachRound =
    let
        { load, note, options } =
            change set
    in
    { amount = inEachRound |> List.map (change >> .target >> Set.targetName) |> inTurn
    , load = load
    , note = note
    , options = options
    , insteadOf =
        if options == set.options then
            Nothing

        else
            Set.onlyExercise set
    }


inTurn : List String -> String
inTurn amounts =
    case amounts of
        first :: others ->
            if List.all ((==) first) others then
                first

            else
                String.join "-" amounts

        [] ->
            ""


amountWithLoad : Row -> String
amountWithLoad { amount, load } =
    case load of
        Nothing ->
            amount

        Just Heavy ->
            amount ++ " " ++ Set.loadName Heavy

        Just kilograms ->
            amount ++ " at " ++ Set.loadName kilograms


rowDetail : Row -> String
rowDetail { load, note, insteadOf } =
    List.filterMap identity [ Maybe.map Set.loadName load, note, Maybe.map (\{ name } -> "instead of " ++ name) insteadOf ] |> String.join ", "


describeRow : Row -> String
describeRow given =
    amountWithLoad given ++ " " ++ Set.name given
