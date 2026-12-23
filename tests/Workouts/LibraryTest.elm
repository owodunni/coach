module Workouts.LibraryTest exposing (suite)

import Exercises.Exercise as Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import NonEmpty
import Test exposing (Test)
import Timer.Format as Format
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Library as Library
import Workouts.Prescription as Prescription
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Library"
        [ Test.test "finds every workout by its own id" <|
            \() ->
                Library.all
                    |> List.filterMap (.id >> Library.find)
                    |> Expect.equal Library.all
        , Test.test "every exercise can be looked up" <|
            \() ->
                Library.all
                    |> List.concatMap blocks
                    |> List.concatMap exercises
                    |> List.filter (\exercise -> Exercises.find exercise.id /= Just exercise)
                    |> Expect.equal []
        , Test.test "no block has rounds that its format never reaches" <|
            \() ->
                Library.all
                    |> List.concatMap blocks
                    |> List.filter
                        (\{ prescription } ->
                            Format.roundCount prescription.format
                                |> Maybe.map (\count -> List.length (NonEmpty.toList prescription.rounds) > count)
                                |> Maybe.withDefault False
                        )
                    |> Expect.equal []
        , Test.test "a skill block prepares for an exercise that comes later" <|
            \() ->
                Library.all
                    |> List.concatMap (blocks >> skillsNothingNeeds)
                    |> Expect.equal []
        ]


blocks : Workout -> List Block
blocks =
    Workout.blocks >> NonEmpty.toList


exercises : Block -> List Exercise
exercises { prescription } =
    Prescription.allSets prescription |> List.map .exercise


skillsNothingNeeds : List Block -> List Exercise
skillsNothingNeeds =
    List.foldr
        (\block { needed, unneeded } ->
            { needed = List.concatMap Exercise.skills (exercises block) ++ needed
            , unneeded =
                if block.kind == Main Skill then
                    List.filter (\exercise -> not (List.member exercise needed)) (exercises block) ++ unneeded

                else
                    unneeded
            }
        )
        { needed = [], unneeded = [] }
        >> .unneeded
