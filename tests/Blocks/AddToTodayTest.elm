module Blocks.AddToTodayTest exposing (suite)

import Blocks.AddToToday as AddToToday
import Exercises.Library as Exercises
import Expect
import Html
import Pressing
import Samples
import Test exposing (Test)
import Test.Html.Query as Query
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Set as Set


suite : Test
suite =
    Test.test "a block that has a substitute today can be removed, and not added once more" <|
        \() ->
            AddToToday.viewButton (Samples.workout "Today" ( metcon "annie~sit-up--air-squat", [ metcon "fran" ] )) (metcon "annie")
                |> Maybe.map (List.singleton >> Html.div [] >> Query.fromHtml >> Pressing.press [])
                |> Expect.equal (Just (Ok (AddToToday.RemoveBlock (Samples.workout "Today" ( metcon "annie~sit-up--air-squat", [ metcon "fran" ] )) 0)))


metcon : String -> Block
metcon name =
    Samples.block name (Main Metcon) (Samples.amrap 600 [ Set.reps 10 Exercises.airSquat ])
