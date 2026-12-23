module Workouts.BlockResult exposing (BlockResult, describe, kindName)

import Workouts.Attempt as Attempt exposing (Attempt)
import Workouts.Block as Block
import Workouts.Score as Score exposing (Score)


type alias BlockResult =
    { attempt : Attempt
    , score : Score
    }


kindName : BlockResult -> String
kindName { attempt } =
    Block.kindName attempt.block.kind


describe : BlockResult -> String
describe { attempt, score } =
    Score.describe score ++ ", " ++ Attempt.ratingName (Attempt.rating attempt)
