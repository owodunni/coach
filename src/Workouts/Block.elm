module Workouts.Block exposing (Block, Kind(..), MainBlock, MainKind(..), kindName, withSkills)

import NonEmpty exposing (NonEmpty)
import Workouts.Prescription exposing (Prescription)


type alias Block =
    { kind : Kind
    , prescription : Prescription
    }


type Kind
    = WarmUp
    | Skill
    | Main MainKind


{-| What the workout is about, after the skill blocks that lead up to it.
-}
type alias MainBlock =
    { skills : List Prescription
    , kind : MainKind
    , prescription : Prescription
    }


type MainKind
    = Strength
    | Metcon


withSkills : MainBlock -> NonEmpty Block
withSkills { skills, kind, prescription } =
    let
        main : Block
        main =
            { kind = Main kind, prescription = prescription }
    in
    case List.map (Block Skill) skills of
        first :: others ->
            ( first, others ++ [ main ] )

        [] ->
            ( main, [] )


kindName : Kind -> String
kindName kind =
    case kind of
        WarmUp ->
            "Warm-up"

        Skill ->
            "Skill"

        Main Strength ->
            "Strength"

        Main Metcon ->
            "Metcon"
