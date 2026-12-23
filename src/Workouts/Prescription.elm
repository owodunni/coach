module Workouts.Prescription exposing (Prescription, Round, Row, allSets, mapSets, overview, roundRows)

import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format exposing (Format)
import Workouts.Set as Set exposing (Set)


{-| The rounds are done in order, and start over when the format has more of them.
-}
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
    NonEmpty.get (number - 1) rounds |> NonEmpty.toList |> List.map (\set -> row set [ set ])


allSets : Prescription -> List Set
allSets { rounds } =
    NonEmpty.toList rounds |> List.concatMap NonEmpty.toList


mapSets : (Set -> Set) -> Prescription -> Prescription
mapSets change prescription =
    { prescription | rounds = NonEmpty.map (NonEmpty.map change) prescription.rounds }


{-| One list for all rounds when they hold the same exercises, as in 21-15-9.
Otherwise one list for each round.
-}
overview : Prescription -> NonEmpty (List Row)
overview { rounds } =
    let
        ( first, others ) =
            NonEmpty.map NonEmpty.toList rounds
    in
    if List.all (\round -> List.map Set.name round == List.map Set.name first) others then
        ( List.indexedMap (\index set -> row set (List.filterMap (List.drop index >> List.head) (first :: others))) first
        , []
        )

    else
        NonEmpty.map (List.map (\set -> row set [ set ])) ( first, others )


row : Set -> List Set -> Row
row set inEachRound =
    { amount = Set.amount inEachRound, name = Set.name set, exercise = set.exercise }
