module Library.CollectionTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Id
import Library.Collection as Collection exposing (Collection, Items)
import Samples
import Test exposing (Test)
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Set as Set


suite : Test
suite =
    Test.describe "Library.Collection"
        [ Test.test "a composed workout with a star is there as long as its blocks are, and only for today once one is retired" <|
            \() ->
                let
                    foundIn : Collection -> ( Int, Int )
                    foundIn library =
                        let
                            collection : Collection
                            collection =
                                Collection.withComposed [ Id.fromString "_burpees_walk" ] library
                        in
                        ( List.length collection.workouts, List.length collection.retired.workouts )

                    libraryWith : List Block -> List Block -> Collection
                    libraryWith blocks retired =
                        { equipment = [], exercises = Exercises.all, blocks = blocks, workouts = [], retired = { nothing | blocks = retired } }
                in
                [ libraryWith [ burpees, walk ] [], libraryWith [ burpees ] [ walk ], libraryWith [ burpees ] [] ]
                    |> List.map foundIn
                    |> Expect.equal [ ( 1, 0 ), ( 0, 1 ), ( 0, 0 ) ]
        ]


nothing : Items
nothing =
    { equipment = [], exercises = [], blocks = [], workouts = [] }


burpees : Block
burpees =
    Samples.block "burpees" (Main Metcon) (Samples.amrap 600 [ Set.reps 10 Exercises.burpee ])


walk : Block
walk =
    Samples.block "walk" CoolDown (Samples.amrap 60 [ Set.reps 10 Exercises.airSquat ])
