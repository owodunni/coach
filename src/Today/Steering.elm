module Today.Steering exposing (Trained, betterHalf, trainedBefore)

{-| `docs/results.md` has the rules, and says why there are no more.
-}

import Date exposing (Date)
import Distinct
import Exercises.Exercise exposing (Exercise)
import Exercises.Zones as Zones exposing (Zone, Zones)
import NonEmpty
import Timer.Format as Format
import Workouts.Attempt as Attempt
import Workouts.Block as Block
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Results as Results exposing (Results)
import Workouts.Score exposing (Score(..))
import Workouts.Set exposing (Load(..))
import Workouts.Workout as Workout exposing (Workout)


type Trained
    = Trained { zones : List ( Zone, Float ), lastDay : List Prescription }


type Duration
    = UpTo10Minutes
    | UpTo20Minutes
    | Longer


{-| It leaves out today, so that the workout of the day stays when you did it.
-}
trainedBefore : Date -> List Exercise -> Results -> Maybe Trained
trainedBefore today exercises results =
    let
        doneDaysAgo : Int -> List Prescription
        doneDaysAgo daysAgo =
            Results.on (Date.add Date.Days -daysAgo today) exercises results
                |> List.filter countsAsTrained
                |> List.map (.attempt >> Attempt.prescriptionToDo)

        days : List ( Float, List Prescription )
        days =
            [ ( 1, doneDaysAgo 1 ), ( 0.5, doneDaysAgo 2 ), ( 0.25, doneDaysAgo 3 ) ]
                |> List.filter (Tuple.second >> List.isEmpty >> not)

        trainedMost : Zone -> Float
        trainedMost zone =
            days
                |> List.concatMap (\( weight, done ) -> exercisesOf done |> List.filterMap .zones |> List.map (share zone >> (*) weight))
                |> List.maximum
                |> Maybe.withDefault 0
    in
    List.head days
        |> Maybe.map (\( _, lastDay ) -> Trained { zones = Zones.all |> List.map (\zone -> ( zone, trainedMost zone )), lastDay = lastDay })


countsAsTrained : BlockResult -> Bool
countsAsTrained { attempt, score } =
    case score of
        StoppedEarly { seconds } ->
            Block.isMain attempt.block && seconds >= 120

        _ ->
            Block.isMain attempt.block


{-| A workout that ties with the last of the better half is in it too.
-}
betterHalf : Maybe Trained -> List Workout -> ( List Workout, List Workout )
betterHalf trained workouts =
    case trained of
        Nothing ->
            ( workouts, [] )

        Just before ->
            let
                overlaps : List ( Int, Workout )
                overlaps =
                    List.map (\workout -> ( overlap before workout, workout )) workouts

                highestInHalf : Int
                highestInHalf =
                    List.map Tuple.first overlaps
                        |> List.sort
                        |> List.drop ((List.length workouts - 1) // 2)
                        |> List.head
                        |> Maybe.withDefault 0
            in
            overlaps
                |> List.partition (\( itsOverlap, _ ) -> itsOverlap <= highestInHalf)
                |> Tuple.mapBoth (List.map Tuple.second) (List.map Tuple.second)


{-| In thousandths, because sums of the same fractions in another order are not always equal.
-}
overlap : Trained -> Workout -> Int
overlap (Trained { zones, lastDay }) workout =
    let
        prescriptions : List Prescription
        prescriptions =
            NonEmpty.toList (Workout.blocksToDo workout) |> List.filter Block.isMain |> List.map .prescription

        everyZone : Zones
        everyZone =
            Zones.from { main = Zones.all, lesser = [] }

        zonesTrained : List Zones
        zonesTrained =
            case exercisesOf prescriptions of
                [] ->
                    -- A video does not say what it trains.
                    [ everyZone ]

                exercises ->
                    List.map (.zones >> Maybe.withDefault everyZone) exercises

        zonesOverlap : Zones -> Float
        zonesOverlap itsZones =
            zones |> List.map (Tuple.mapFirst (\zone -> share zone itsZones)) |> weightedAverage

        extraWhenSame : (List Prescription -> a) -> Float
        extraWhenSame toValue =
            if toValue prescriptions == toValue lastDay then
                0.125

            else
                0
    in
    (zonesTrained |> List.map (zonesOverlap >> Tuple.pair 1) |> weightedAverage)
        + extraWhenSame isHeavy
        + extraWhenSame durationOf
        |> (*) 1000
        |> round


share : Zone -> Zones -> Float
share zone zones =
    if List.member zone (Zones.toZones zones).main then
        1

    else if List.member zone (Zones.toZones zones).lesser then
        0.5

    else
        0


exercisesOf : List Prescription -> List Exercise
exercisesOf =
    List.concatMap Prescription.exercises >> Distinct.byId


isHeavy : List Prescription -> Bool
isHeavy =
    List.concatMap Prescription.allSets >> List.any (.load >> (==) (Just Heavy))


durationOf : List Prescription -> Duration
durationOf prescriptions =
    let
        seconds : Int
        seconds =
            prescriptions |> List.map (.format >> Format.totalSeconds) |> List.sum
    in
    if seconds <= 10 * 60 then
        UpTo10Minutes

    else if seconds <= 20 * 60 then
        UpTo20Minutes

    else
        Longer


weightedAverage : List ( Float, Float ) -> Float
weightedAverage weighted =
    let
        weights : Float
        weights =
            weighted |> List.map Tuple.first |> List.sum
    in
    if weights == 0 then
        0

    else
        (weighted |> List.map (\( weight, number ) -> weight * number) |> List.sum) / weights
