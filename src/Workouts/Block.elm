module Workouts.Block exposing (Block, Kind(..), MainBlock, MainKind(..), kindName, withSkillBlocks)

import NonEmpty exposing (NonEmpty)
import Workouts.Prescription exposing (Prescription)


type alias Block =
    { kind : Kind
    , prescription : Prescription
    }


type Kind
    = WarmUp
    | SkillBlock
    | Main MainKind


type alias MainBlock =
    { skillBlocks : List Prescription
    , kind : MainKind
    , prescription : Prescription
    }


type MainKind
    = Strength
    | Metcon


withSkillBlocks : MainBlock -> NonEmpty Block
withSkillBlocks { skillBlocks, kind, prescription } =
    let
        main : Block
        main =
            { kind = Main kind, prescription = prescription }
    in
    case List.map (Block SkillBlock) skillBlocks of
        first :: others ->
            ( first, others ++ [ main ] )

        [] ->
            ( main, [] )


kindName : Kind -> String
kindName kind =
    case kind of
        WarmUp ->
            "Warm-up"

        SkillBlock ->
            "Skill"

        Main Strength ->
            "Strength"

        Main Metcon ->
            "Metcon"
