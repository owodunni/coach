module Exercises.EquipmentLibrary exposing (all, barbell, dumbbells, freeWeights, jumpRope, kettlebell, machines, plyoBox, pullUpBar)

import Exercises.Equipment exposing (Equipment, Group)


all : List Equipment
all =
    [ barbell
    , dumbbells
    , kettlebell
    , Equipment "weighted-ball" "Weighted ball" freeWeights
    , Equipment "weight-vest" "Weight vest" freeWeights
    , pullUpBar
    , Equipment "gymnastic-rings" "Gymnastic rings" barsAndRings
    , Equipment "dip-bars" "Dip bars" barsAndRings
    , Equipment "suspension-trainer" "Suspension trainer" barsAndRings
    , Equipment "wall" "Wall" barsAndRings
    , plyoBox
    , Equipment "climbing-rope" "Rope to climb" barsAndRings
    , Equipment "ghd-machine" "GHD machine" barsAndRings
    , Equipment "rowing-machine" "Rowing machine" machines
    , Equipment "ski-erg" "SkiErg" machines
    , Equipment "bike" "BikeErg or bicycle" machines
    , Equipment "assault-bike" "Assault Bike" machines
    , Equipment "space-to-run" "Space to run" machines
    , jumpRope
    , Equipment "swimming-pool" "Swimming pool" machines
    , Equipment "sandbag" "Sandbag" oddObjects
    , Equipment "sled" "Sled" oddObjects
    , Equipment "tyre" "Tyre" oddObjects
    , Equipment "sledgehammer" "Sledgehammer" oddObjects
    , Equipment "battle-rope" "Battle rope" oddObjects
    ]


barbell : Equipment
barbell =
    Equipment "barbell" "Barbell" freeWeights


dumbbells : Equipment
dumbbells =
    Equipment "dumbbells" "Dumbbells" freeWeights


kettlebell : Equipment
kettlebell =
    Equipment "kettlebell" "Kettlebell" freeWeights


pullUpBar : Equipment
pullUpBar =
    Equipment "pull-up-bar" "Pull-up bar" barsAndRings


plyoBox : Equipment
plyoBox =
    Equipment "plyo-box" "Plyo box" barsAndRings


jumpRope : Equipment
jumpRope =
    Equipment "jump-rope" "Jump rope" machines


freeWeights : Group
freeWeights =
    Group "freeWeights" "Free weights" 1


barsAndRings : Group
barsAndRings =
    Group "barsAndRings" "Bars, rings and bodyweight" 2


machines : Group
machines =
    Group "machines" "Machines and cardio" 3


oddObjects : Group
oddObjects =
    Group "oddObjects" "Sandbags and odd objects" 4
