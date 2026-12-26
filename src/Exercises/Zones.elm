module Exercises.Zones exposing (Zone(..), Zones, all, from, lesserZones, mainZones, name)

{-| The parts of the body that work in an exercise. A stretch has none.
-}


type Zones
    = Zones { main : List Zone, lesser : List Zone }


type Zone
    = Thighs
    | Hips
    | LowerLegs
    | Push
    | Pull
    | Core


all : List Zone
all =
    [ Thighs, Hips, LowerLegs, Push, Pull, Core ]


{-| A zone that is in both is a main one.
-}
from : { main : List Zone, lesser : List Zone } -> Zones
from given =
    Zones
        { main = all |> List.filter (\zone -> List.member zone given.main)
        , lesser = all |> List.filter (\zone -> List.member zone given.lesser && not (List.member zone given.main))
        }


mainZones : Zones -> List Zone
mainZones (Zones zones) =
    zones.main


lesserZones : Zones -> List Zone
lesserZones (Zones zones) =
    zones.lesser


name : Zone -> String
name zone =
    case zone of
        Thighs ->
            "Thighs"

        Hips ->
            "Hips"

        LowerLegs ->
            "Lower legs"

        Push ->
            "Push"

        Pull ->
            "Pull"

        Core ->
            "Core"
