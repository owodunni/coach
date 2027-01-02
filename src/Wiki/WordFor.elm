module Wiki.WordFor exposing (format, kind, muscle, zone)

import Exercises.Muscle exposing (Muscle(..))
import Exercises.Zones exposing (Zone(..))
import Timer.Format exposing (Format(..))
import Wiki.Glossary as Glossary
import Wiki.Word as Word exposing (Definition, Word)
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

        Main Flow ->
            Word.definition Glossary.flow

        CoolDown ->
            Word.definition Glossary.coolDown


format : Format -> Definition
format given =
    case given of
        ForTime _ ->
            Word.definition Glossary.forTime

        Amrap _ ->
            Word.definition Glossary.amrap

        AmrapWithRest _ ->
            Word.definition Glossary.amrapWithRest

        OwnPace _ _ ->
            Word.definition Glossary.ownPace

        Emom _ ->
            Word.definition Glossary.emom

        Intervals _ ->
            Word.definition Glossary.intervals

        FollowAlong _ ->
            Word.definition Glossary.followAlong


zone : Zone -> Word Zone
zone given =
    case given of
        Thighs ->
            Glossary.thighs

        Hips ->
            Glossary.hips

        LowerLegs ->
            Glossary.lowerLegs

        Push ->
            Glossary.push

        Pull ->
            Glossary.pull

        Core ->
            Glossary.core


muscle : Muscle -> Word Muscle
muscle given =
    case given of
        Quads ->
            Glossary.quads

        Glutes ->
            Glossary.glutes

        Hamstrings ->
            Glossary.hamstrings

        LowerBack ->
            Glossary.lowerBack

        Calves ->
            Glossary.calves

        Shins ->
            Glossary.shins

        Chest ->
            Glossary.chest

        Shoulders ->
            Glossary.shoulders

        Triceps ->
            Glossary.triceps

        UpperBack ->
            Glossary.upperBack

        Traps ->
            Glossary.traps

        Biceps ->
            Glossary.biceps

        Forearms ->
            Glossary.forearms

        Abs ->
            Glossary.abs

        Obliques ->
            Glossary.obliques
