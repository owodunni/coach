module Wiki.WordFor exposing (format, kind)

import Timer.Format exposing (Format(..))
import Wiki.Glossary as Glossary
import Wiki.Word as Word exposing (Definition)
import Workouts.Block exposing (Kind(..), MainKind(..))


kind : Kind -> Definition
kind given =
    case given of
        WarmUp ->
            Word.definition Glossary.warmUp

        SkillBlock ->
            Word.definition Glossary.skillBlock

        Main Strength ->
            Word.definition Glossary.strength

        Main Metcon ->
            Word.definition Glossary.metcon

        CoolDown ->
            Word.definition Glossary.coolDown


format : Format -> Definition
format given =
    case given of
        ForTime _ ->
            Word.definition Glossary.forTime

        Amrap _ ->
            Word.definition Glossary.amrap

        OwnPace _ ->
            Word.definition Glossary.ownPace

        Emom _ ->
            Word.definition Glossary.emom

        Intervals _ ->
            Word.definition Glossary.intervals
