module Workouts.Prescription exposing (Overview(..), Prescription, Round, Row, allSets, mapSets, overview, roundRows, startsOver)

import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format)
import Workouts.Set as Set exposing (Set)


type alias Prescription =
    { format : Format
    , rounds : NonEmpty Round
    }


type alias Round =
    NonEmpty Set


type alias Row =
    { amount : String
    , name : String
    , exercise : Exercise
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


type Overview
    = EveryRound (List Row)
    | RoundByRound (NonEmpty (List Row))


overview : Prescription -> Overview
overview { rounds } =
    let
        ( first, others ) =
            NonEmpty.map NonEmpty.toList rounds
    in
    if List.all (sameButForAmounts first) others then
        first
            |> List.indexedMap (\index set -> row set (List.filterMap (List.drop index >> List.head) (first :: others)))
            |> EveryRound

    else
        RoundByRound (NonEmpty.map (List.map (\set -> row set [ set ])) ( first, others ))


sameButForAmounts : List Set -> List Set -> Bool
sameButForAmounts one other =
    (List.length one == List.length other)
        && List.all identity (List.map2 Set.differOnlyInAmount one other)


startsOver : Prescription -> Bool
startsOver { format, rounds } =
    case rounds of
        ( _, [] ) ->
            False

        ( _, others ) ->
            Format.fixedRoundCount format /= Just (1 + List.length others)


row : Set -> List Set -> Row
row set inEachRound =
    { amount = Set.amountInEachRound inEachRound, name = Set.name set, exercise = set.exercise }
