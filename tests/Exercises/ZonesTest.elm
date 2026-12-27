module Exercises.ZonesTest exposing (suite)

import Exercises.Muscle exposing (Muscle(..))
import Exercises.Zones as Zones exposing (Zone(..), Zones)
import Expect
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Exercises.Zones"
        [ Test.test "a stretch does not hide the muscles that we know" <|
            \() ->
                Zones.together [ squat, stretch ]
                    |> Expect.equal squat
        , Test.test "goes by zone when we do not know the muscles of each, and what is main in one stays main" <|
            \() ->
                Zones.together [ squat, Zones.from { main = [ Hips ], lesser = [ Pull ] } ]
                    |> Expect.equal (Zones.from { main = [ Thighs, Hips ], lesser = [ Pull ] })
        ]


squat : Zones
squat =
    Zones.fromMuscles { main = [ Quads ], lesser = [ Glutes ] }


stretch : Zones
stretch =
    Zones.from { main = [], lesser = [] }
