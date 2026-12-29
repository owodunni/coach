module Today.LastDays exposing (Day, before, byTurn)

{-| What you did in the last days, and what Today showed you without you doing it.
-}

import Date exposing (Date)
import Id exposing (BlockId)
import Library.Collection as Collection exposing (Collection)
import Today.History as History exposing (History)
import Workouts.Block as Block
import Workouts.BlockId as BlockId
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Results as Results exposing (Results)
import Workouts.Score as Score
import Workouts.Workout as Workout exposing (Workout)


type alias Day =
    { daysAgo : Int, done : List BlockResult, notDone : List Workout }


{-| It leaves out today, so that the workout of the day stays when you did it.
-}
before : Date -> { collection : Collection, results : Results, history : History } -> List Day
before today { collection, results, history } =
    List.range 1 7
        |> List.map
            (\daysAgo ->
                let
                    date : Date
                    date =
                        Date.add Date.Days -daysAgo today
                in
                { daysAgo = daysAgo
                , done = Results.on date (Collection.known collection).exercises results |> List.filter countsAsDone
                , notDone =
                    History.on date history
                        |> List.filter (.isDone >> not)
                        |> List.filterMap (\{ id } -> Collection.findWorkout id collection)
                }
            )


countsAsDone : BlockResult -> Bool
countsAsDone { attempt, score } =
    Block.isMain attempt.block && (Score.secondsUntilStopped score |> Maybe.map (\seconds -> seconds >= 120) |> Maybe.withDefault True)


{-| Those without a main block of the last days come first, and then the others, the longest ago first.
-}
byTurn : List Day -> List Workout -> List (List Workout)
byTurn days workouts =
    let
        blocksByDay : List ( Int, List BlockId )
        blocksByDay =
            List.map (\day -> ( day.daysAgo, mainBlocks day )) days

        lastSeen : Workout -> Maybe Int
        lastSeen workout =
            blocksByDay
                |> List.filter (\( _, blocks ) -> List.any (\block -> List.member block blocks) (Workout.mainBlocks workout))
                |> List.map Tuple.first
                |> List.minimum

        withLastSeen : List ( Maybe Int, Workout )
        withLastSeen =
            List.map (\workout -> ( lastSeen workout, workout )) workouts
    in
    (Nothing :: (blocksByDay |> List.map Tuple.first |> List.sort |> List.reverse |> List.map Just))
        |> List.map (\seen -> withLastSeen |> List.filter (Tuple.first >> (==) seen) |> List.map Tuple.second)


mainBlocks : Day -> List BlockId
mainBlocks { done, notDone } =
    List.map (.attempt >> .block >> .id >> BlockId.withoutSubstitutes) done ++ List.concatMap Workout.mainBlocks notDone
