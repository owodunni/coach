module Today.Steering exposing (Trained, betterHalf, trainedBefore)

{-| Which workouts train something else than you did in the last days. `docs/results.md` says why it
goes by this and not by more.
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
import Workouts.Workout exposing (Workout)


type Trained
    = Trained { zones : List ( Zone, Float ), lastDay : Effort }


type alias Effort =
    { isHeavy : Bool, duration : Duration }


type Duration
    = UpTo10Minutes
    | UpTo20Minutes
    | Longer


{-| Nothing when you did no main block in the last days. It leaves out today, so that the workout of
the day stays when you did it.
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
        |> Maybe.map
            (\( _, lastDay ) ->
                Trained
                    { zones = Zones.all |> List.map (\zone -> ( zone, trainedMost zone ))
                    , lastDay = effortOf lastDay
                    }
            )


countsAsTrained : BlockResult -> Bool
countsAsTrained { attempt, score } =
    Block.isMain attempt.block
        && (case score of
                StoppedEarly { seconds } ->
                    seconds >= 120

                _ ->
                    True
           )


{-| The first half trains the most different things. A workout that ties with the last of them is in it
too, so without anything trained they all are.
-}
betterHalf : Maybe Trained -> List Workout -> ( List Workout, List Workout )
betterHalf trained workouts =
    case trained of
        Nothing ->
            ( workouts, [] )

        Just before ->
            let
                withOverlap : List ( Int, Workout )
                withOverlap =
                    workouts |> List.map (\workout -> ( overlap before workout, workout ))

                highestInHalf : Int
                highestInHalf =
                    List.map Tuple.first withOverlap
                        |> List.sort
                        |> List.drop ((List.length workouts - 1) // 2)
                        |> List.head
                        |> Maybe.withDefault 0
            in
            withOverlap
                |> List.partition (\( its, _ ) -> its <= highestInHalf)
                |> Tuple.mapBoth (List.map Tuple.second) (List.map Tuple.second)


{-| In thousandths, because sums of the same fractions in another order are not always equal.
-}
overlap : Trained -> Workout -> Int
overlap (Trained { zones, lastDay }) { blocks } =
    let
        prescriptions : List Prescription
        prescriptions =
            NonEmpty.toList blocks |> List.filter Block.isMain |> List.map .prescription

        effort : Effort
        effort =
            effortOf prescriptions

        exerciseOverlap : Exercise -> Float
        exerciseOverlap exercise =
            zones |> List.map (\( zone, trained ) -> ( shareOrUnknown zone exercise, trained )) |> weightedAverage
    in
    (exercisesOf prescriptions |> List.map exerciseOverlap |> average)
        + extraWhen (effort.isHeavy == lastDay.isHeavy)
        + extraWhen (effort.duration == lastDay.duration)
        |> (*) 1000
        |> round


extraWhen : Bool -> Float
extraWhen isTheSame =
    if isTheSame then
        0.125

    else
        0


{-| An exercise that does not say its zones counts as all of them, so that it neither helps nor hurts.
-}
shareOrUnknown : Zone -> Exercise -> Float
shareOrUnknown zone { zones } =
    zones |> Maybe.map (share zone) |> Maybe.withDefault 1


share : Zone -> Zones -> Float
share zone zones =
    if List.member zone (Zones.mainZones zones) then
        1

    else if List.member zone (Zones.lesserZones zones) then
        0.5

    else
        0


exercisesOf : List Prescription -> List Exercise
exercisesOf =
    List.concatMap Prescription.allSets >> List.concatMap (.options >> NonEmpty.toList) >> Distinct.byId


effortOf : List Prescription -> Effort
effortOf prescriptions =
    { isHeavy = prescriptions |> List.concatMap Prescription.allSets |> List.any (.load >> (==) (Just Heavy))
    , duration = prescriptions |> List.map (.format >> Format.totalSeconds) |> List.sum |> durationOf
    }


durationOf : Int -> Duration
durationOf seconds =
    if seconds <= 10 * 60 then
        UpTo10Minutes

    else if seconds <= 20 * 60 then
        UpTo20Minutes

    else
        Longer


average : List Float -> Float
average numbers =
    numbers |> List.map (Tuple.pair 1) |> weightedAverage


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
