module Wiki.WordFor exposing (format, kind, muscle, zone)

import Exercises.Muscle exposing (Muscle(..))
import Exercises.Zones exposing (Zone(..))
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


zone : Zone -> Definition
zone given =
    case given of
        Thighs ->
            Word.definition Glossary.thighs

        Hips ->
            Word.definition Glossary.hips

        LowerLegs ->
            Word.definition Glossary.lowerLegs

        Push ->
            Word.definition Glossary.push

        Pull ->
            Word.definition Glossary.pull

        Core ->
            Word.definition Glossary.core


muscle : Muscle -> Definition
muscle given =
    case given of
        Quads ->
            Word.definition Glossary.quads

        Glutes ->
            Word.definition Glossary.glutes

        Hamstrings ->
            Word.definition Glossary.hamstrings

        LowerBack ->
            Word.definition Glossary.lowerBack

        Calves ->
            Word.definition Glossary.calves

        Shins ->
            Word.definition Glossary.shins

        Chest ->
            Word.definition Glossary.chest

        Shoulders ->
            Word.definition Glossary.shoulders

        Triceps ->
            Word.definition Glossary.triceps

        UpperBack ->
            Word.definition Glossary.upperBack

        Traps ->
            Word.definition Glossary.traps

        Biceps ->
            Word.definition Glossary.biceps

        Forearms ->
            Word.definition Glossary.forearms

        Abs ->
            Word.definition Glossary.abs

        Obliques ->
            Word.definition Glossary.obliques
