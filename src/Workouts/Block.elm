module Workouts.Block exposing (Block, Kind(..), MainBlock, MainKind(..), fromMainBlock, kindName)

import Workouts.Prescription exposing (Prescription)


type alias Block =
    { kind : Kind
    , prescription : Prescription
    }


type Kind
    = WarmUp
    | Main MainKind


{-| Any block but the warm-up.
-}
type alias MainBlock =
    { kind : MainKind
    , prescription : Prescription
    }


type MainKind
    = Skill
    | Strength
    | Metcon


fromMainBlock : MainBlock -> Block
fromMainBlock { kind, prescription } =
    { kind = Main kind, prescription = prescription }


kindName : Kind -> String
kindName kind =
    case kind of
        WarmUp ->
            "Warm-up"

        Main Skill ->
            "Skill"

        Main Strength ->
            "Strength"

        Main Metcon ->
            "Metcon"
