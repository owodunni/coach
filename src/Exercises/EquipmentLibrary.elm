module Exercises.EquipmentLibrary exposing (all, barbell, dumbbells, jumpRope, kettlebell, plyoBox, pullUpBar)

import Exercises.Equipment exposing (Equipment, Group(..))


all : List Equipment
all =
    [ barbell
    , dumbbells
    , kettlebell
    , Equipment "weighted-ball" "Weighted ball" FreeWeights
    , Equipment "weight-vest" "Weight vest" FreeWeights
    , pullUpBar
    , Equipment "gymnastic-rings" "Gymnastic rings" BarsAndRings
    , Equipment "dip-bars" "Dip bars" BarsAndRings
    , Equipment "suspension-trainer" "Suspension trainer" BarsAndRings
    , Equipment "wall" "Wall" BarsAndRings
    , plyoBox
    , Equipment "climbing-rope" "Rope to climb" BarsAndRings
    , Equipment "ghd-machine" "GHD machine" BarsAndRings
    , Equipment "rowing-machine" "Rowing machine" Machines
    , Equipment "ski-erg" "SkiErg" Machines
    , Equipment "bike" "BikeErg or bicycle" Machines
    , Equipment "assault-bike" "Assault Bike" Machines
    , Equipment "space-to-run" "Space to run" Machines
    , jumpRope
    , Equipment "swimming-pool" "Swimming pool" Machines
    , Equipment "sandbag" "Sandbag" OddObjects
    , Equipment "sled" "Sled" OddObjects
    , Equipment "tyre" "Tyre" OddObjects
    , Equipment "sledgehammer" "Sledgehammer" OddObjects
    , Equipment "battle-rope" "Battle rope" OddObjects
    ]


barbell : Equipment
barbell =
    Equipment "barbell" "Barbell" FreeWeights


dumbbells : Equipment
dumbbells =
    Equipment "dumbbells" "Dumbbells" FreeWeights


kettlebell : Equipment
kettlebell =
    Equipment "kettlebell" "Kettlebell" FreeWeights


pullUpBar : Equipment
pullUpBar =
    Equipment "pull-up-bar" "Pull-up bar" BarsAndRings


plyoBox : Equipment
plyoBox =
    Equipment "plyo-box" "Plyo box" BarsAndRings


jumpRope : Equipment
jumpRope =
    Equipment "jump-rope" "Jump rope" Machines
