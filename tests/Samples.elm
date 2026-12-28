module Samples exposing (amrap, attempt, block, cindy, heavyFives, workout)

import ById
import Id
import NonEmpty exposing (NonEmpty)
import Timer.Format exposing (Format(..))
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


attempt : Block -> Attempt
attempt prescribed =
    { block = prescribed, picks = [], changes = [] }


cindy : Workout
cindy =
    all |> ById.find (Id.fromString "cindy") |> Maybe.withDefault heavyFives


heavyFives : Workout
heavyFives =
    Workouts.Library.heavyFives
