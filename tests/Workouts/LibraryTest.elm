module Workouts.LibraryTest exposing (suite)

import Exercises.Exercise as Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import NonEmpty
import Test exposing (Test)
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.Library as Library
import Workouts.Prescription as Prescription
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Library"
        [ Test.test "every exercise can be looked up" <|
            \() ->
                Library.blocks
                    |> List.concatMap exercises
                    |> List.filter (\exercise -> not (List.member exercise Exercises.all))
                    |> Expect.equal []
        , Test.test "no block has rounds that its format never reaches" <|
            \() ->
                Library.blocks
                    |> List.filter
                        (\{ prescription } ->
                            Format.fixedRoundCount prescription.format
                                |> Maybe.map (\count -> List.length (NonEmpty.toList prescription.rounds) > count)
                                |> Maybe.withDefault False
                        )
                    |> Expect.equal []
        , Test.test "a skill block prepares for an exercise that comes later" <|
            \() ->
                Library.all
                    |> List.concatMap (blocks >> skillsNothingNeeds)
                    |> Expect.equal []
        , Test.test "every workout is made of blocks that can be looked up" <|
            \() ->
                Library.all
                    |> List.concatMap blocks
                    |> List.filter (\block -> not (List.member block Library.blocks))
                    |> Expect.equal []
        , Test.test "every pairing is with a block that can be looked up" <|
            \() ->
                Library.blocks
                    |> List.concatMap .pairings
                    |> List.filter (\id -> not (List.any (\block -> block.id == id) Library.blocks))
                    |> Expect.equal []
        , Test.test "a skill block is paired only with blocks that need its skill" <|
            \() ->
                Library.blocks
                    |> List.filter (.kind >> (==) SkillBlock)
                    |> List.concatMap
                        (\skillBlock ->
                            Library.blocks
                                |> List.filter (Block.arePaired skillBlock)
                                |> List.concatMap (\block -> skillsNothingNeeds [ skillBlock, block ])
                        )
                    |> Expect.equal []
        ]


blocks : Workout -> List Block
blocks =
    .blocks >> NonEmpty.toList


exercises : Block -> List Exercise
exercises { prescription } =
    Prescription.allSets prescription |> List.concatMap (.options >> NonEmpty.toList)


skillsNothingNeeds : List Block -> List Exercise
skillsNothingNeeds =
    List.foldr
        (\block { needed, unneeded } ->
            { needed = List.concatMap Exercise.skills (exercises block) ++ needed
            , unneeded =
                if block.kind == SkillBlock then
                    List.filter (\exercise -> not (List.member exercise needed)) (exercises block) ++ unneeded

                else
                    unneeded
            }
        )
        { needed = [], unneeded = [] }
        >> .unneeded
