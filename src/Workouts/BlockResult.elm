module Workouts.BlockResult exposing (BlockResult, describe, kindName)

import Workouts.Attempt as Attempt exposing (Attempt)
import Workouts.Block as Block
import Workouts.Score as Score exposing (Score(..))


type alias BlockResult =
    { attempt : Attempt
    , score : Score
    }


kindName : BlockResult -> String
kindName { attempt } =
    Block.kindName attempt.block.kind


{-| Nobody can say yet whether a block that was not finished would have been Rx.
-}
describe : BlockResult -> String
describe { attempt, score } =
    case score of
        StoppedEarly _ ->
            Score.describe score

        _ ->
            Score.describe score ++ ", " ++ Attempt.ratingName (Attempt.rating attempt)
