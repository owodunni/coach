module Workouts.EarlierResults exposing (Compared(..), EarlierResult, EarlierResults, LookBack(..), best, from, lookBack, none, ofBlock, ofWorkout)

{-| Your results, read once and arranged to look them up while a screen is drawn. Only those of main blocks: the others have no
score to compare.
-}

import ById exposing (ById)
import Date exposing (Date)
import Dict exposing (Dict)
import Exercises.Exercise exposing (Exercise)
import Id exposing (BlockId, WorkoutId)
import List.Extra as List
import Workouts.Attempt as Attempt exposing (Attempt, Rating(..))
import Workouts.BlockId as BlockId
import Workouts.BlockResult as BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription exposing (Work)
import Workouts.Results as Results exposing (Results)
import Workouts.Score as Score


type EarlierResults
    = EarlierResults
        { byBlock : ById Id.Block (List EarlierResult)
        , byDay : Dict ( Int, String ) (List EarlierResult)
        }


{-| What was prescribed, and the work that was left of it with your picks and changes.
-}
type alias EarlierResult =
    { date : Date, result : BlockResult, prescribed : Work, done : Work }


{-| There is no best of a block that you only complete.
-}
type LookBack
    = Best ( Compared, EarlierResult )
    | LastDone Date


{-| What your best was, for the block that you are about to do.
-}
type Compared
    = AsPrescribed
    | WithTheseChanges
    | WithOtherChanges


none : EarlierResults
none =
    EarlierResults { byBlock = ById.group (always []) [], byDay = Dict.empty }


from : List Exercise -> Results -> EarlierResults
from exercises results =
    let
        newestFirst : List ( WorkoutId, EarlierResult )
        newestFirst =
            Results.read exercises results
                |> List.filter (.result >> BlockResult.countsAsDone)
                |> List.sortBy (.startedAt >> negate)
                |> List.map (\{ date, workout, result } -> ( workout, toEarlier date result ))
    in
    EarlierResults
        { byBlock =
            List.map Tuple.second newestFirst
                |> ById.group (\{ result } -> [ BlockId.withoutSubstitutes result.attempt.block.id ])
        , byDay =
            List.foldl
                (\( workout, earlier ) -> Dict.update (dayOf earlier.date workout) (Maybe.withDefault [] >> (::) earlier >> Just))
                Dict.empty
                newestFirst
        }


toEarlier : Date -> BlockResult -> EarlierResult
toEarlier date ({ attempt } as result) =
    { date = date, result = result, prescribed = Prescription.work attempt.block.prescription, done = Prescription.work (Attempt.prescriptionToDo attempt) }


dayOf : Date -> WorkoutId -> ( Int, String )
dayOf date workout =
    ( Date.toRataDie date, Id.toString workout )


{-| In the order in which you did them.
-}
ofWorkout : Date -> WorkoutId -> EarlierResults -> List EarlierResult
ofWorkout date workout (EarlierResults { byDay }) =
    Dict.get (dayOf date workout) byDay |> Maybe.withDefault []


{-| The newest first, also of the same block with other substitutes.
-}
ofBlock : BlockId -> EarlierResults -> List EarlierResult
ofBlock id (EarlierResults { byBlock }) =
    ById.get (BlockId.withoutSubstitutes id) byBlock |> Maybe.withDefault []


{-| Before you start: what to go for.
-}
lookBack : Attempt -> EarlierResults -> Maybe LookBack
lookBack attempt results =
    let
        earlier : List EarlierResult
        earlier =
            ofBlock attempt.block.id results
    in
    case best attempt earlier of
        Just found ->
            Just (Best found)

        Nothing ->
            List.find (.result >> .score >> Score.secondsUntilStopped >> (==) Nothing) earlier |> Maybe.map (.date >> LastDone)


{-| Of the same work as you are about to do, or else of the block as prescribed, or else with other changes. A substitute that is part of a composed
workout is a change of the block it was made from.
-}
best : Attempt -> List EarlierResult -> Maybe ( Compared, EarlierResult )
best attempt earlier =
    let
        prescribed : Work
        prescribed =
            Prescription.work attempt.block.prescription

        toDo : Work
        toDo =
            Prescription.work (Attempt.prescriptionToDo attempt)

        highestOf : ( Compared, EarlierResult -> Bool ) -> Maybe ( Compared, EarlierResult )
        highestOf ( compared, isCompared ) =
            List.filter isCompared earlier |> highest |> Maybe.map (Tuple.pair compared)
    in
    [ ( WithTheseChanges, \{ done } -> Attempt.rating attempt == Scaled && done == toDo )
    , ( AsPrescribed, \each -> each.done == prescribed || (each.prescribed == prescribed && Attempt.rating each.result.attempt == Rx) )
    , ( WithOtherChanges, .prescribed >> (==) prescribed )
    ]
        |> List.filterMap highestOf
        |> List.head


{-| The newest of those that are as good.
-}
highest : List EarlierResult -> Maybe EarlierResult
highest =
    List.filterMap (\each -> Score.rank each.result.score |> Maybe.map (\rank -> ( rank, each )))
        >> List.reverse
        >> List.sortBy Tuple.first
        >> List.reverse
        >> List.head
        >> Maybe.map Tuple.second
