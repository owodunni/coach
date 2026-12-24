module Workouts.Prescription exposing (Overview(..), Prescription, Round, Row, allSets, amountWithLoad, describeRow, mapSets, overview, roundRows, rowDetail, startsOver)

import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format)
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
    }


roundRows : Int -> Prescription -> List Row
roundRows number { rounds } =
    NonEmpty.getCycling (number - 1) rounds |> NonEmpty.toList |> List.map (\set -> row set [ set ])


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
overview { rounds } =
    let
        ( first, others ) =
            NonEmpty.map NonEmpty.toList rounds
    in
    if List.all (sameButForReps first) others then
        first
            |> List.indexedMap (\index set -> row set (List.filterMap (List.drop index >> List.head) (first :: others)))
            |> EveryRound

    else
        RoundByRound (NonEmpty.map (List.map (\set -> row set [ set ])) ( first, others ))


sameButForReps : List Set -> List Set -> Bool
sameButForReps one other =
    (List.length one == List.length other)
        && List.all identity (List.map2 Set.differOnlyInReps one other)


startsOver : Prescription -> Bool
startsOver { format, rounds } =
    case rounds of
        ( _, [] ) ->
            False

        ( _, others ) ->
            Format.fixedRoundCount format /= Just (1 + List.length others)


row : Set -> List Set -> Row
row { load, note, options } inEachRound =
    { amount = inEachRound |> List.map (.target >> Set.targetName) |> inTurn, load = load, note = note, options = options }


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
rowDetail { load, note } =
    List.filterMap identity [ Maybe.map Set.loadName load, note ] |> String.join ", "


describeRow : Row -> String
describeRow given =
    amountWithLoad given ++ " " ++ Set.name given
