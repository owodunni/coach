module Workouts.BlockResult exposing (BlockResult, countsAsDone, describe, kindName)

import Workouts.Attempt as Attempt exposing (Attempt)
import Workouts.Block as Block
import Workouts.Score as Score exposing (Score)


type alias BlockResult =
    { attempt : Attempt
    , score : Score
    }


{-| Not when you stopped within two minutes, or when it is only around the workout, such as a warm-up.
-}
countsAsDone : BlockResult -> Bool
countsAsDone { attempt, score } =
    Block.isMain attempt.block && (Score.secondsUntilStopped score |> Maybe.map (\seconds -> seconds >= 120) |> Maybe.withDefault True)


kindName : BlockResult -> String
kindName { attempt } =
    Block.kindName attempt.block.kind


{-| Nobody can say yet whether a block that was not finished would have been Rx.
-}
describe : BlockResult -> String
describe { attempt, score } =
    if Score.secondsUntilStopped score == Nothing then
        Score.describe score ++ ", " ++ Attempt.ratingName (Attempt.rating attempt)

    else
        Score.describe score
