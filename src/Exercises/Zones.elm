module Exercises.Zones exposing (Working, Zone(..), Zones, all, from, fromMuscles, knownMuscles, muscles, musclesOf, name, toZones, together, zoneOf)

{-| The parts of the body that work in an exercise. A stretch has none.
-}

import Exercises.Muscle as Muscle exposing (Muscle(..))


type Zones
    = ByZone (Working Zone)
    | ByMuscle (Working Muscle)


type alias Working part =
    { main : List part, lesser : List part }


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


from : Working Zone -> Zones
from =
    inOrder all >> ByZone


fromMuscles : Working Muscle -> Zones
fromMuscles =
    inOrder Muscle.all >> ByMuscle


{-| What is in both is a main one.
-}
inOrder : List part -> Working part -> Working part
inOrder parts { main, lesser } =
    { main = parts |> List.filter (\part -> List.member part main)
    , lesser = parts |> List.filter (\part -> List.member part lesser && not (List.member part main))
    }


toZones : Zones -> Working Zone
toZones zones =
    case zones of
        ByZone working ->
            working

        ByMuscle { main, lesser } ->
            inOrder all { main = List.map zoneOf main, lesser = List.map zoneOf lesser }


knownMuscles : Zones -> Maybe (Working Muscle)
knownMuscles zones =
    case zones of
        ByZone _ ->
            Nothing

        ByMuscle working ->
            Just working


{-| By muscle only when we know those of each.
-}
together : List Zones -> Zones
together each =
    each
        |> List.filter (\zones -> toZones zones /= { main = [], lesser = [] })
        |> List.foldr (knownMuscles >> Maybe.map2 (::)) (Just [])
        |> Maybe.map (union >> fromMuscles)
        |> Maybe.withDefault (List.map toZones each |> union |> from)


union : List (Working part) -> Working part
union each =
    { main = List.concatMap .main each, lesser = List.concatMap .lesser each }


{-| All those of a zone, when that is all we know.
-}
muscles : List Zones -> Working Muscle
muscles =
    List.map musclesIn >> union >> inOrder Muscle.all


musclesIn : Zones -> Working Muscle
musclesIn zones =
    case zones of
        ByZone { main, lesser } ->
            { main = List.concatMap musclesOf main, lesser = List.concatMap musclesOf lesser }

        ByMuscle working ->
            working


musclesOf : Zone -> List Muscle
musclesOf zone =
    Muscle.all |> List.filter (zoneOf >> (==) zone)


zoneOf : Muscle -> Zone
zoneOf muscle =
    case muscle of
        Quads ->
            Thighs

        Glutes ->
            Hips

        Hamstrings ->
            Hips

        LowerBack ->
            Hips

        Calves ->
            LowerLegs

        Shins ->
            LowerLegs

        Chest ->
            Push

        Shoulders ->
            Push

        Triceps ->
            Push

        UpperBack ->
            Pull

        Traps ->
            Pull

        Biceps ->
            Pull

        Forearms ->
            Pull

        Abs ->
            Core

        Obliques ->
            Core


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
