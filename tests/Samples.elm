module Samples exposing (amrap, attempt, block, cindy, followAlong, heavyFives, workout)

import ById
import Exercises.Exercise exposing (Exercise)
import Exercises.Video as Video
import Id
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..))
import Workouts.Attempt exposing (Attempt)
import Workouts.Block as Block exposing (Block, Kind)
import Workouts.Library exposing (all)
import Workouts.Prescription exposing (Prescription)
import Workouts.Set exposing (Set)
import Workouts.Workout exposing (Workout)


workout : String -> NonEmpty Block -> Workout
workout name blocks =
    { id = Id.fromString name, name = name, blocks = blocks, video = Nothing, sources = [], remix = Nothing }


block : String -> Kind -> Prescription -> Block
block name kind prescription =
    let
        unnamed : Block
        unnamed =
            Block.unnamed kind prescription
    in
    { unnamed | id = Id.fromString name, name = name }


amrap : Int -> List Set -> Prescription
amrap seconds sets =
    { format = Amrap { seconds = seconds }, rounds = ( sets, [] ) }


followAlong : List Exercise -> Prescription
followAlong exercises =
    { format =
        Video.fromId "LxzLP2GQjNQ"
            |> Maybe.map (\video -> FollowAlong { video = video, seconds = 600, equipment = [], exercises = exercises })
            |> Maybe.withDefault Format.tabata
    , rounds = ( [], [] )
    }


attempt : Block -> Attempt
attempt prescribed =
    { block = prescribed, picks = [], changes = [] }


cindy : Workout
cindy =
    all |> ById.find (Id.fromString "cindy") |> Maybe.withDefault heavyFives


heavyFives : Workout
heavyFives =
    Workouts.Library.heavyFives
