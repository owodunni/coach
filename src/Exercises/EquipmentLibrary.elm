module Exercises.EquipmentLibrary exposing (all, barbell, dumbbells, jumpRope, kettlebell, machines, plyoBox, pullUpBar)

import Exercises.Equipment exposing (Equipment, Group)
import Id


all : List Equipment
all =
    [ barbell
    , dumbbells
    , kettlebell
    , equipment "weighted-ball" "Weighted ball" freeWeights
    , equipment "weight-vest" "Weight vest" freeWeights
    , pullUpBar
    , equipment "gymnastic-rings" "Gymnastic rings" barsAndRings
    , equipment "dip-bars" "Dip bars" barsAndRings
    , equipment "suspension-trainer" "Suspension trainer" barsAndRings
    , equipment "wall" "Wall" barsAndRings
    , plyoBox
    , equipment "climbing-rope" "Rope to climb" barsAndRings
    , equipment "ghd-machine" "GHD machine" barsAndRings
    , equipment "rowing-machine" "Rowing machine" machines
    , equipment "ski-erg" "SkiErg" machines
    , equipment "bike" "BikeErg or bicycle" machines
    , equipment "assault-bike" "Assault Bike" machines
    , equipment "space-to-run" "Space to run" machines
    , jumpRope
    , equipment "swimming-pool" "Swimming pool" machines
    , equipment "sandbag" "Sandbag" oddObjects
    , equipment "sled" "Sled" oddObjects
    , equipment "tyre" "Tyre" oddObjects
    , equipment "sledgehammer" "Sledgehammer" oddObjects
    , equipment "battle-rope" "Battle rope" oddObjects
    ]


equipment : String -> String -> Group -> Equipment
equipment id name itsGroup =
    { id = Id.fromString id, name = name, group = itsGroup }


group : String -> String -> Int -> Group
group id name position =
    { id = Id.fromString id, name = name, position = position }


barbell : Equipment
barbell =
    equipment "barbell" "Barbell" freeWeights


dumbbells : Equipment
dumbbells =
    equipment "dumbbells" "Dumbbells" freeWeights


kettlebell : Equipment
kettlebell =
    equipment "kettlebell" "Kettlebell" freeWeights


pullUpBar : Equipment
pullUpBar =
    equipment "pull-up-bar" "Pull-up bar" barsAndRings


plyoBox : Equipment
plyoBox =
    equipment "plyo-box" "Plyo box" barsAndRings


jumpRope : Equipment
jumpRope =
    equipment "jump-rope" "Jump rope" machines


freeWeights : Group
freeWeights =
    group "freeWeights" "Free weights" 1


barsAndRings : Group
barsAndRings =
    group "barsAndRings" "Bars, rings and bodyweight" 2


machines : Group
machines =
    group "machines" "Machines and cardio" 3


oddObjects : Group
oddObjects =
    group "oddObjects" "Sandbags and odd objects" 4
