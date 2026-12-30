module Today.Steering exposing (Trained, betterHalf, isLikeYesterday, trainedBefore)

{-| `docs/results.md` has the rules, and says why there are no more.
-}

import Distinct
import Exercises.Exercise exposing (Exercise)
import Exercises.Zones as Zones exposing (Zone, Zones)
import Timer.Format as Format
import Today.LastDays exposing (Day)
import Workouts.Attempt as Attempt
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set exposing (Load(..))
import Workouts.Workout as Workout exposing (Workout)


type Trained
    = Trained { zones : List ( Zone, Float ), lastDay : List Prescription }


type Duration
    = UpTo10Minutes
    | UpTo20Minutes
    | Longer


{-| What Today showed yesterday counts as trained too, or skipping it would give you one like it today.
-}
trainedBefore : List Day -> Maybe Trained
trainedBefore lastDays =
    let
        weightOf : Int -> Maybe Float
        weightOf daysAgo =
            [ ( 1, 1 ), ( 2, 0.5 ), ( 3, 0.25 ) ] |> List.filter (Tuple.first >> (==) daysAgo) |> List.head |> Maybe.map Tuple.second

        prescriptionsOf : Day -> { done : List Prescription, shown : List Prescription }
        prescriptionsOf { daysAgo, done, notDone } =
            { done = List.map (.attempt >> Attempt.prescriptionToDo) done
            , shown =
                if daysAgo == 1 then
                    List.map .prescription notDone

                else
                    []
            }

        days : List ( Float, { done : List Prescription, shown : List Prescription } )
        days =
            lastDays
                |> List.sortBy .daysAgo
                |> List.filterMap (\day -> weightOf day.daysAgo |> Maybe.map (\weight -> ( weight, prescriptionsOf day )))
                |> List.filter (\( _, { done, shown } ) -> not (List.isEmpty (done ++ shown)))

        trainedMost : Zone -> Float
        trainedMost zone =
            days
                |> List.concatMap (\( weight, { done, shown } ) -> exercisesOf (done ++ shown) |> List.filterMap .zones |> List.map (share zone >> (*) weight))
                |> List.maximum
                |> Maybe.withDefault 0
    in
    List.head days
        |> Maybe.map
            (\( _, { done, shown } ) ->
                Trained
                    { zones = Zones.all |> List.map (\zone -> ( zone, trainedMost zone ))
                    , lastDay =
                        if List.isEmpty done then
                            shown

                        else
                            done
                    }
            )


mainPrescriptions : Workout -> List Prescription
mainPrescriptions =
    Workout.mainBlocks >> List.map .prescription


{-| When at least half of the zones that either of them is for, are zones of both. A block that does not say its zones cannot be compared.
What you did yesterday and what Today showed count each by itself.
-}
isLikeYesterday : List Day -> Workout -> Bool
isLikeYesterday lastDays workout =
    let
        zones : List Zone
        zones =
            mainZones (mainPrescriptions workout)

        isLike : List Prescription -> Bool
        isLike prescriptions =
            let
                others : List Zone
                others =
                    mainZones prescriptions

                shared : List Zone
                shared =
                    List.filter (\zone -> List.member zone others) zones
            in
            not (List.isEmpty shared) && 2 * List.length shared >= List.length zones + List.length others - List.length shared
    in
    lastDays
        |> List.filter (.daysAgo >> (==) 1)
        |> List.concatMap (\{ done, notDone } -> [ List.map (.attempt >> Attempt.prescriptionToDo) done, List.map .prescription notDone ])
        |> List.any isLike


mainZones : List Prescription -> List Zone
mainZones prescriptions =
    let
        worked : List Zone
        worked =
            exercisesOf prescriptions |> List.filterMap .zones |> List.concatMap (Zones.toZones >> .main)
    in
    List.filter (\zone -> List.member zone worked) Zones.all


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
            mainPrescriptions workout

        everyZone : Zones
        everyZone =
            Zones.from { main = Zones.all, lesser = [] }

        zonesTrained : List Zones
        zonesTrained =
            case exercisesOf prescriptions of
                [] ->
                    -- A video that does not say its exercises.
                    [ everyZone ]

                exercises ->
                    List.map (.zones >> Maybe.withDefault everyZone) exercises

        zonesOverlap : Zones -> Float
        zonesOverlap itsZones =
            let
                { main, lesser } =
                    Zones.toZones itsZones

                trained : Float -> List Zone -> List ( Float, Float )
                trained weight working =
                    List.filter (Tuple.first >> isIn working) zones |> List.map (Tuple.mapFirst (always weight))
            in
            trained 1 main ++ trained 0.5 lesser |> weightedAverage

        isIn : List Zone -> Zone -> Bool
        isIn working zone =
            List.member zone working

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
