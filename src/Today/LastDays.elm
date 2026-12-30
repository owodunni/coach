module Today.LastDays exposing (Day, before, byTurn, doneLately, isFromYesterday, shareBlock)

{-| What you did in the last days, and what Today showed you without you doing it.
-}

import Date exposing (Date)
import Exercises.Exercise exposing (Exercise)
import Id exposing (BlockId)
import Library.Collection as Collection exposing (Collection)
import NonEmpty
import Today.History as History exposing (History)
import Workouts.Block as Block exposing (Block)
import Workouts.BlockId as BlockId
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Results as Results exposing (Results)
import Workouts.Score as Score
import Workouts.Workout as Workout exposing (Workout)


{-| What counts as not done are the main blocks of a workout that you skipped, or did not get to.
-}
type alias Day =
    { daysAgo : Int, done : List BlockResult, notDone : List Block }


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

                    exercises : List Exercise
                    exercises =
                        (Collection.known collection).exercises

                    done : List BlockResult
                    done =
                        doneOn date exercises results

                    shown : List Block
                    shown =
                        History.shownOn date exercises history

                    others : List Block
                    others =
                        History.on date history
                            |> List.filter (\{ isDone } -> isDone || List.isEmpty shown)
                            |> List.filterMap (\{ id } -> Collection.findWorkout id collection)
                            |> List.concatMap Workout.mainBlocks
                in
                { daysAgo = daysAgo
                , done = done
                , notDone = shown ++ others |> List.filter (\block -> not (List.member (originalId block) (List.map (.attempt >> .block >> originalId) done)))
                }
            )


{-| With today, because it shows what you did, and steers nothing.
-}
doneLately : Date -> { collection : Collection, results : Results } -> List BlockResult
doneLately today { collection, results } =
    List.range 0 6
        |> List.concatMap (\daysAgo -> doneOn (Date.add Date.Days -daysAgo today) (Collection.known collection).exercises results)


doneOn : Date -> List Exercise -> Results -> List BlockResult
doneOn date exercises =
    Results.on date exercises >> List.filter countsAsDone


originalId : Block -> BlockId
originalId =
    .id >> BlockId.withoutSubstitutes


countsAsDone : BlockResult -> Bool
countsAsDone { attempt, score } =
    Block.isMain attempt.block && (Score.secondsUntilStopped score |> Maybe.map (\seconds -> seconds >= 120) |> Maybe.withDefault True)


{-| Those without a main block of the last days come first, and then the others, the longest ago first. At the very end are
those that have nothing but the blocks of yesterday.
-}
byTurn : List Day -> List Workout -> List { lastSeen : Maybe Int, workouts : List Workout }
byTurn days workouts =
    let
        blocksByDay : List ( Int, List BlockId )
        blocksByDay =
            List.map (\day -> ( day.daysAgo, mainBlocks day )) days

        lastSeen : Workout -> Maybe Int
        lastSeen workout =
            let
                blocks : List BlockId
                blocks =
                    mainBlockIds workout
            in
            blocksByDay
                |> List.filter (Tuple.second >> List.any (\id -> List.member id blocks))
                |> List.map Tuple.first
                |> List.minimum

        withLastSeen : List ( Maybe Int, Workout )
        withLastSeen =
            List.map (\workout -> ( lastSeen workout, workout )) again

        ( yesterdays, again ) =
            List.partition (isYesterdays days) workouts
    in
    ((Nothing :: (blocksByDay |> List.map Tuple.first |> List.sort |> List.reverse |> List.map Just))
        |> List.map (\seen -> { lastSeen = seen, workouts = withLastSeen |> List.filter (Tuple.first >> (==) seen) |> List.map Tuple.second })
    )
        ++ [ { lastSeen = Just 1, workouts = yesterdays } ]


isYesterdays : List Day -> Workout -> Bool
isYesterdays days workout =
    let
        blocks : List BlockId
        blocks =
            mainBlockIds workout

        isSame : List BlockId -> Bool
        isSame others =
            not (List.isEmpty others) && List.all (\id -> List.member id others) blocks && List.all (\id -> List.member id blocks) others
    in
    days
        |> List.filter (.daysAgo >> (==) 1)
        |> List.any (\{ done, notDone } -> List.any isSame [ List.map (.attempt >> .block >> originalId) done, List.map originalId notDone, List.map originalId notDone ++ List.map (.attempt >> .block >> originalId) done ])


{-| At least a part of it is.
-}
isFromYesterday : List Day -> Workout -> Bool
isFromYesterday days workout =
    days |> List.filter (.daysAgo >> (==) 1) |> List.any (mainBlocks >> isIn workout)


shareBlock : Workout -> Workout -> Bool
shareBlock one other =
    isIn one (mainBlockIds other)


{-| A block with substitutes is still that block.
-}
isIn : Workout -> List BlockId -> Bool
isIn workout blocks =
    mainBlockIds workout |> List.any (\id -> List.member id blocks)


{-| Your changes leave the ids of its blocks as they are, and working out what is left to do with those takes long.
-}
mainBlockIds : Workout -> List BlockId
mainBlockIds { blocks } =
    NonEmpty.toList blocks |> List.filter Block.isMain |> List.map originalId


mainBlocks : Day -> List BlockId
mainBlocks { done, notDone } =
    List.map originalId (List.map (.attempt >> .block) done ++ notDone)
