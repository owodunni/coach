module Workouts.PairingsTest exposing (suite)

import Dict
import Expect
import Fuzzers
import Test exposing (Test)
import Workouts.Block as Block
import Workouts.Pairings as Pairings


suite : Test
suite =
    Test.fuzz Fuzzers.blocks "Workouts.Pairings finds the same blocks as comparing them all, in the same order" <|
        \blocks ->
            List.map (\block -> Dict.values (Pairings.with block (Pairings.among blocks))) blocks
                |> Expect.equal (List.map (\block -> List.filter (Block.arePaired block) blocks) blocks)
