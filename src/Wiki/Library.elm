module Wiki.Library exposing (all, contents, find)

import ById
import Clock.Timeline as Timeline exposing (Cue(..), Phase(..))
import Exercises.Equipment as Equipment exposing (Equipment, Group(..))
import Exercises.EquipmentLibrary as EquipmentLibrary
import Exercises.Exercise exposing (Exercise, Skill(..), Substitute(..))
import Exercises.Library as Exercises
import Exercises.Muscle exposing (Muscle(..))
import Exercises.Source exposing (Source)
import Exercises.Zones exposing (Zone(..))
import Timer.Format exposing (CappedRounds, Format(..))
import Wiki.Article as Article exposing (Article, Section)
import Wiki.Contents exposing (Contents)
import Wiki.Examples as Examples
import Wiki.Glossary as Glossary
import Wiki.Parts exposing (Parts, anyNumber, both, called, endOneOf, endRecord, field, inWords, knownAs, madeWith, notShown, numberOf, one, oneOf, oneOrMore, optional, or, record, secondsOf, with)
import Wiki.Picture exposing (Picture(..))
import Workouts.Attempt exposing (Attempt, Change(..), Rating(..))
import Workouts.Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Favourites as Favourites
import Workouts.Filter exposing (Filter, TimeLimit(..))
import Workouts.Prescription exposing (Prescription)
import Workouts.Score exposing (Measure(..), Score(..))
import Workouts.Set exposing (Load(..), Set, Target(..))
import Workouts.Workout exposing (Remix, Workout)


all : List Article
all =
    List.concatMap .articles sections


contents : Contents
contents =
    { introduction = Examples.introduction
    , sections = sections
    , equipment = EquipmentLibrary.all
    , exercises = Exercises.all
    }


find : String -> Maybe Article
find id =
    ById.find id all


sections : List Section
sections =
    [ { title = "The plan", articles = thePlan }
    , { title = "The exercise", articles = theExercise }
    , { title = "The body", articles = theBody }
    , { title = "What you did", articles = whatYouDid }
    , { title = "Time", articles = aboutTime }
    , { title = "Programming", articles = aboutProgramming }
    , { title = "Around the workout", articles = aroundTheWorkout }
    ]


thePlan : List Article
thePlan =
    [ Article.about Glossary.workout
        (record Workout
            |> field .id notShown
            |> field .name (called "Name")
            |> field .blocks (oneOrMore (one Glossary.block))
            |> field .video (optional (called "Video"))
            |> field .sources (anyNumber (one Glossary.source))
            |> field .remix (optional (one Glossary.remix))
            |> endRecord
        )
        |> Article.withPicture (Zoom Examples.introduction.zoomedIn)
    , Article.about Glossary.block
        (record Block
            |> field .id notShown
            |> field .name (called "Name")
            |> field .kind (one Glossary.kind)
            |> field .company (one Glossary.company)
            |> field .prescription (one Glossary.prescription)
            |> field .goal (optional (one Glossary.goal))
            |> field .pairings (anyNumber (one Glossary.pairing))
            |> field .video (optional (called "Video"))
            |> field .sources (anyNumber (one Glossary.source))
            |> endRecord
        )
        |> Article.withPicture (Blocks Examples.introduction.withEveryKind)
    , Article.about Glossary.goal
        inWords
        |> Article.withPicture (Blocks Examples.introduction.withEveryKind)
    , Article.about Glossary.pairing
        inWords
    , Article.about Glossary.source
        (record Source
            |> field .title (called "Title")
            |> field .address (called "Address on the web")
            |> endRecord
        )
    , Article.about Glossary.kind
        (oneOf
            (\warmUp skillBlock main coolDown value ->
                case value of
                    WarmUp ->
                        warmUp

                    SkillBlock ->
                        skillBlock

                    Main _ ->
                        main

                    CoolDown ->
                        coolDown
            )
            |> or (one Glossary.warmUp)
            |> or (one Glossary.skillBlock)
            |> or (one Glossary.mainBlock)
            |> or (one Glossary.coolDown)
            |> endOneOf
        )
        |> Article.withPicture (Blocks Examples.introduction.withEveryKind)
    , Article.about Glossary.warmUp
        (madeWith WarmUp)
        |> Article.withPicture (Blocks Examples.introduction.withEveryKind)
    , Article.about Glossary.skillBlock
        (madeWith SkillBlock)
        |> Article.withPicture (Blocks Examples.introduction.withEveryKind)
    , Article.about Glossary.mainBlock
        (madeWith Main |> with strengthOrMetcon)
        |> Article.withPicture (Blocks Examples.introduction.withEveryKind)
    , Article.about Glossary.coolDown
        (madeWith CoolDown)
        |> Article.withPicture (Blocks Examples.introduction.withEveryKind)
    , Article.about Glossary.strength
        (madeWith Strength)
    , Article.about Glossary.metcon
        (madeWith Metcon)
    , Article.about Glossary.prescription
        (record Prescription
            |> field .format (one Glossary.format)
            |> field .rounds (oneOrMore (one Glossary.round))
            |> endRecord
        )
        |> Article.withPicture (Rounds Examples.takingTurns)
    , Article.about Glossary.round
        (anyNumber (one Glossary.set))
        |> Article.withPicture (Rounds Examples.takingTurns)
    , Article.about Glossary.set
        (record Set
            |> field .target (one Glossary.target)
            |> field .smallerTarget (optional (one Glossary.target |> knownAs Glossary.scaling))
            |> field .load (optional (one Glossary.load))
            |> field .options (both (one Glossary.exercise) (anyNumber (one Glossary.option)))
            |> field .note (optional (one Glossary.note))
            |> endRecord
        )
        |> Article.withPicture (PartsOfSet Examples.heavySet)
    , Article.about Glossary.option
        (one Glossary.exercise)
    , Article.about Glossary.target
        (oneOf
            (\reps meters calories seconds asManyAsYouCan value ->
                case value of
                    Reps _ ->
                        reps

                    Meters _ ->
                        meters

                    Calories _ ->
                        calories

                    Seconds _ ->
                        seconds

                    AsManyAsYouCan ->
                        asManyAsYouCan
            )
            |> or (called "Repetitions")
            |> or (called "A distance, for men and for women")
            |> or (called "Calories, for men and for women")
            |> or (called "A time")
            |> or (called "As many as you can")
            |> endOneOf
        )
        |> Article.withPicture (PartsOfSet Examples.heavySet)
    , Article.about Glossary.load
        (oneOf
            (\kilograms heavy value ->
                case value of
                    Kilograms _ ->
                        kilograms

                    Heavy ->
                        heavy
            )
            |> or (called "Kilograms, for men and for women")
            |> or (called "Heavy")
            |> endOneOf
        )
        |> Article.withPicture (PartsOfSet Examples.heavySet)
    , Article.about Glossary.note
        inWords
    , Article.idea Glossary.repScheme
        |> Article.withPicture (Rounds Examples.repScheme)
    , Article.idea Glossary.chipper
        |> Article.withPicture (Rounds Examples.chipper)
    , Article.idea Glossary.couplet
        |> Article.withPicture (Rounds Examples.repScheme)
    , Article.idea Glossary.triplet
        |> Article.withPicture (Rounds Examples.triplet)
    , Article.idea Glossary.volume
    , Article.idea Glossary.unbroken
    , Article.idea Glossary.heavyDay
    , Article.about Glossary.company
        (oneOf
            (\solo withPartner value ->
                case value of
                    Solo ->
                        solo

                    WithPartner ->
                        withPartner
            )
            |> or (called "One person")
            |> or (called "Partners")
            |> endOneOf
        )
    ]


theExercise : List Article
theExercise =
    [ Article.about Glossary.exercise
        (record Exercise
            |> field .id notShown
            |> field .name (called "Name")
            |> field .equipment (anyNumber (one Glossary.equipment))
            |> field .summary (called "Summary")
            |> field .steps (anyNumber (called "Steps"))
            |> field .skills (anyNumber (one Glossary.skill))
            |> field .scalings (anyNumber (one Glossary.scaling))
            |> field .substitutes (anyNumber (one Glossary.substitute))
            |> field .video (optional (called "Video"))
            |> field .sources (anyNumber (one Glossary.source))
            |> field .zones (optional (called "Main and lesser zones, or muscles"))
            |> endRecord
        )
    , Article.idea Glossary.function
    , Article.idea Glossary.modality
    , Article.idea Glossary.weightlifting
    , Article.idea Glossary.gymnastics
    , Article.idea Glossary.monostructural
    , Article.idea Glossary.compoundExercise
    , Article.about Glossary.equipment
        (record Equipment
            |> field .id notShown
            |> field .name (called "Name")
            |> field .group equipmentGroup
            |> endRecord
        )
    , Article.about Glossary.favourite
        (madeWith Favourites.fromIds |> with (anyNumber equipmentById))
    , Article.about Glossary.skill
        (madeWith Skill |> with (one Glossary.exercise))
        |> Article.withPicture (WaysToFit Exercises.toesToBar)
    , Article.about Glossary.scaling
        inWords
        |> Article.withPicture (WaysToFit Exercises.toesToBar)
    , Article.about Glossary.substitute
        (madeWith Substitute |> with (called "How many times as much of it to do") |> with exerciseById)
        |> Article.withPicture (WaysToFit Exercises.toesToBar)
    , Article.idea Glossary.level
    , Article.idea Glossary.practice
    , Article.idea Glossary.stretch
    , Article.idea Glossary.rangeOfMotion
    , Article.idea Glossary.workCapacity
    , Article.idea Glossary.strict
    , Article.idea Glossary.kipping
    , Article.idea Glossary.hollow
    , Article.idea Glossary.arch
    ]


theBody : List Article
theBody =
    [ Article.about Glossary.zone zone
        |> Article.withPicture (Muscles Exercises.cleanAndJerk)
    , Article.about Glossary.muscle muscle
        |> Article.withPicture (Muscles Exercises.thruster)
    , Article.about Glossary.thighs
        (madeWith Thighs)
        |> Article.withPicture (OneZone Thighs)
    , Article.about Glossary.hips
        (madeWith Hips)
        |> Article.withPicture (OneZone Hips)
    , Article.about Glossary.lowerLegs
        (madeWith LowerLegs)
        |> Article.withPicture (OneZone LowerLegs)
    , Article.about Glossary.push
        (madeWith Push)
        |> Article.withPicture (OneZone Push)
    , Article.about Glossary.pull
        (madeWith Pull)
        |> Article.withPicture (OneZone Pull)
    , Article.about Glossary.core
        (madeWith Core)
        |> Article.withPicture (OneZone Core)
    , Article.about Glossary.quads
        (madeWith Quads)
        |> Article.withPicture (OneMuscle Quads)
    , Article.about Glossary.glutes
        (madeWith Glutes)
        |> Article.withPicture (OneMuscle Glutes)
    , Article.about Glossary.hamstrings
        (madeWith Hamstrings)
        |> Article.withPicture (OneMuscle Hamstrings)
    , Article.about Glossary.lowerBack
        (madeWith LowerBack)
        |> Article.withPicture (OneMuscle LowerBack)
    , Article.about Glossary.calves
        (madeWith Calves)
        |> Article.withPicture (OneMuscle Calves)
    , Article.about Glossary.shins
        (madeWith Shins)
        |> Article.withPicture (OneMuscle Shins)
    , Article.about Glossary.chest
        (madeWith Chest)
        |> Article.withPicture (OneMuscle Chest)
    , Article.about Glossary.shoulders
        (madeWith Shoulders)
        |> Article.withPicture (OneMuscle Shoulders)
    , Article.about Glossary.triceps
        (madeWith Triceps)
        |> Article.withPicture (OneMuscle Triceps)
    , Article.about Glossary.upperBack
        (madeWith UpperBack)
        |> Article.withPicture (OneMuscle UpperBack)
    , Article.about Glossary.traps
        (madeWith Traps)
        |> Article.withPicture (OneMuscle Traps)
    , Article.about Glossary.biceps
        (madeWith Biceps)
        |> Article.withPicture (OneMuscle Biceps)
    , Article.about Glossary.forearms
        (madeWith Forearms)
        |> Article.withPicture (OneMuscle Forearms)
    , Article.about Glossary.abs
        (madeWith Abs)
        |> Article.withPicture (OneMuscle Abs)
    , Article.about Glossary.obliques
        (madeWith Obliques)
        |> Article.withPicture (OneMuscle Obliques)
    ]


whatYouDid : List Article
whatYouDid =
    [ Article.about Glossary.attempt
        (record Attempt
            |> field .block (one Glossary.block)
            |> field .picks (anyNumber (both notShown (one Glossary.option)))
            |> field .changes (anyNumber (both (one Glossary.exercise) (one Glossary.change)))
            |> endRecord
        )
    , Article.about Glossary.change
        (oneOf
            (\scale scaleTo substituteWith value ->
                case value of
                    Scale _ ->
                        scale

                    ScaleTo _ ->
                        scaleTo

                    SubstituteWith _ _ ->
                        substituteWith
            )
            |> or (one Glossary.change |> knownAs Glossary.scaling)
            |> or (called "A scaling to a smaller target")
            |> or (one Glossary.change |> knownAs Glossary.substitute)
            |> endOneOf
        )
        |> Article.withPicture (Result Examples.scaled)
    , Article.about Glossary.rx
        (madeWith Rx)
        |> Article.withPicture (Result Examples.asPrescribed)
    , Article.about Glossary.scaled
        (madeWith Scaled)
        |> Article.withPicture (Result Examples.scaled)
    , Article.about Glossary.rating
        (oneOf
            (\rx scaled value ->
                case value of
                    Rx ->
                        rx

                    Scaled ->
                        scaled
            )
            |> or (one Glossary.rx)
            |> or (one Glossary.scaled)
            |> endOneOf
        )
    , Article.about Glossary.score
        (oneOf
            (\time stoppedByCap stoppedEarly roundsAndReps heaviestLoad completed value ->
                case value of
                    Time _ ->
                        time

                    StoppedByCap _ ->
                        stoppedByCap

                    StoppedEarly _ ->
                        stoppedEarly

                    RoundsAndReps _ ->
                        roundsAndReps

                    HeaviestLoad _ ->
                        heaviestLoad

                    Completed ->
                        completed
            )
            |> or (called "Your time")
            |> or (called "How far you were at the cap")
            |> or (called "How far you were when you stopped early")
            |> or (called "Rounds and extra repetitions")
            |> or (called "The heaviest load")
            |> or (called "Completed")
            |> endOneOf
        )
        |> Article.withPicture (Scores Examples.scores)
    , Article.about Glossary.measure
        (oneOf
            (\byTime byRounds byFinishing byLoad byCompletion value ->
                case value of
                    ByTime ->
                        byTime

                    ByRounds ->
                        byRounds

                    ByFinishing ->
                        byFinishing

                    ByLoad _ ->
                        byLoad

                    ByCompletion ->
                        byCompletion
            )
            |> or (called "By time")
            |> or (called "By rounds")
            |> or (called "By finishing before the cap")
            |> or (called "By load")
            |> or (called "By completing it")
            |> endOneOf
        )
        |> Article.withPicture (Scores Examples.scores)
    , Article.about Glossary.result
        (record BlockResult
            |> field .attempt (one Glossary.attempt)
            |> field .score (one Glossary.score)
            |> endRecord
        )
        |> Article.withPicture (Result Examples.scaled)
    ]


aboutTime : List Article
aboutTime =
    [ Article.about Glossary.format
        (oneOf
            (\forTime amrap ownPace emom intervals value ->
                case value of
                    ForTime _ ->
                        forTime

                    Amrap _ ->
                        amrap

                    OwnPace _ ->
                        ownPace

                    Emom _ ->
                        emom

                    Intervals _ ->
                        intervals
            )
            |> or (one Glossary.forTime)
            |> or (one Glossary.amrap)
            |> or (one Glossary.ownPace)
            |> or (one Glossary.emom)
            |> or (one Glossary.intervals)
            |> endOneOf
        )
    , Article.about Glossary.forTime
        (madeWith ForTime |> with cappedRounds)
        |> Article.withPicture (Pace Examples.forTime)
    , Article.about Glossary.amrap
        (madeWith (\seconds -> Amrap { seconds = seconds }) |> with (called "Time"))
        |> Article.withPicture (Pace Examples.amrap)
    , Article.about Glossary.ownPace
        (madeWith OwnPace |> with cappedRounds)
        |> Article.withPicture (Pace Examples.ownPace)
    , Article.about Glossary.emom
        (madeWith (\rounds everySeconds -> Emom { rounds = rounds, everySeconds = everySeconds }) |> with (numberOf Glossary.round) |> with (secondsOf Glossary.round))
        |> Article.withPicture (Pace Examples.emom)
    , Article.about Glossary.intervals
        (madeWith (\rounds workSeconds restSeconds -> Intervals { rounds = rounds, workSeconds = workSeconds, restSeconds = restSeconds }) |> with (numberOf Glossary.round) |> with (called "Work") |> with (secondsOf Glossary.rest))
        |> Article.withPicture (Pace Examples.intervals)
    , Article.idea Glossary.taskPriority
    , Article.idea Glossary.timePriority
    , Article.idea Glossary.duration
    , Article.idea Glossary.transition
    , Article.about Glossary.rest
        (madeWith Rest)
        |> Article.withPicture (Rounds Examples.takingTurns)
    , Article.idea Glossary.cap
    , Article.idea Glossary.split
    , Article.idea Glossary.clock
    , Article.idea Glossary.timer
    , Article.about Glossary.phase
        (oneOf
            (\getReady work rest value ->
                case value of
                    GetReady ->
                        getReady

                    Work ->
                        work

                    Rest ->
                        rest
            )
            |> or (called "Get ready")
            |> or (called "Work")
            |> or (one Glossary.rest)
            |> endOneOf
        )
    , Article.about Glossary.timeline
        (madeWith Timeline.fromFormat |> with (one Glossary.format))
    , Article.about Glossary.cue
        (oneOf
            (\countdown go restNow finished value ->
                case value of
                    Countdown ->
                        countdown

                    Go ->
                        go

                    RestNow ->
                        restNow

                    Finished ->
                        finished
            )
            |> or (called "The last seconds")
            |> or (called "Go")
            |> or (called "Rest")
            |> or (called "Finished")
            |> endOneOf
        )
    ]


cappedRounds : Parts CappedRounds
cappedRounds =
    record CappedRounds
        |> field .rounds (numberOf Glossary.round)
        |> field .rests (oneOrMore (secondsOf Glossary.rest))
        |> field .capSeconds (secondsOf Glossary.cap)
        |> endRecord


aboutProgramming : List Article
aboutProgramming =
    [ Article.idea Glossary.programming
    , Article.idea Glossary.fitness
    , Article.idea Glossary.variance
    , Article.idea Glossary.intensity
    , Article.idea Glossary.stimulus
    ]


aroundTheWorkout : List Article
aroundTheWorkout =
    [ Article.idea Glossary.athlete
    , Article.idea Glossary.box
    , Article.idea Glossary.library
    , Article.idea Glossary.ownWorkout
    , Article.about Glossary.filter
        (record Filter
            |> field .time timeLimit
            |> field .equipment (anyNumber equipmentById)
            |> field .company (one Glossary.company)
            |> endRecord
        )
    , Article.idea Glossary.workoutOfTheDay
    , Article.idea Glossary.history
    , Article.about Glossary.remix
        (record Remix
            |> field .original (called "The original workout")
            |> field .changes (anyNumber (both notShown (both (one Glossary.exercise) (one Glossary.change))))
            |> endRecord
        )
    , Article.idea Glossary.composedWorkout
    , Article.idea Glossary.briefing
    , Article.idea Glossary.wiki
    ]


strengthOrMetcon : Parts MainKind
strengthOrMetcon =
    oneOf
        (\strength metcon value ->
            case value of
                Strength ->
                    strength

                Metcon ->
                    metcon
        )
        |> or (one Glossary.strength)
        |> or (one Glossary.metcon)
        |> endOneOf


timeLimit : Parts (Maybe TimeLimit)
timeLimit =
    oneOf
        (\anyTime minutes minutesOrMore value ->
            case value of
                Nothing ->
                    anyTime

                Just (Minutes _) ->
                    minutes

                Just (MinutesOrMore _) ->
                    minutesOrMore
        )
        |> or (called "As much time as it takes, until you choose")
        |> or (called "The minutes you have")
        |> or (called "The minutes you have, or more")
        |> endOneOf


equipmentGroup : Parts Group
equipmentGroup =
    oneOf
        (\freeWeights barsAndRings machines oddObjects value ->
            case value of
                FreeWeights ->
                    freeWeights

                BarsAndRings ->
                    barsAndRings

                Machines ->
                    machines

                OddObjects ->
                    oddObjects
        )
        |> or (called (Equipment.groupName FreeWeights))
        |> or (called (Equipment.groupName BarsAndRings))
        |> or (called (Equipment.groupName Machines))
        |> or (called (Equipment.groupName OddObjects))
        |> endOneOf


muscle : Parts Muscle
muscle =
    oneOf
        (\quads glutes hamstrings lowerBack calves shins chest shoulders triceps upperBack traps biceps forearms abs obliques value ->
            case value of
                Quads ->
                    quads

                Glutes ->
                    glutes

                Hamstrings ->
                    hamstrings

                LowerBack ->
                    lowerBack

                Calves ->
                    calves

                Shins ->
                    shins

                Chest ->
                    chest

                Shoulders ->
                    shoulders

                Triceps ->
                    triceps

                UpperBack ->
                    upperBack

                Traps ->
                    traps

                Biceps ->
                    biceps

                Forearms ->
                    forearms

                Abs ->
                    abs

                Obliques ->
                    obliques
        )
        |> or (one Glossary.quads)
        |> or (one Glossary.glutes)
        |> or (one Glossary.hamstrings)
        |> or (one Glossary.lowerBack)
        |> or (one Glossary.calves)
        |> or (one Glossary.shins)
        |> or (one Glossary.chest)
        |> or (one Glossary.shoulders)
        |> or (one Glossary.triceps)
        |> or (one Glossary.upperBack)
        |> or (one Glossary.traps)
        |> or (one Glossary.biceps)
        |> or (one Glossary.forearms)
        |> or (one Glossary.abs)
        |> or (one Glossary.obliques)
        |> endOneOf


zone : Parts Zone
zone =
    oneOf
        (\thighs hips lowerLegs push pull core value ->
            case value of
                Thighs ->
                    thighs

                Hips ->
                    hips

                LowerLegs ->
                    lowerLegs

                Push ->
                    push

                Pull ->
                    pull

                Core ->
                    core
        )
        |> or (one Glossary.thighs)
        |> or (one Glossary.hips)
        |> or (one Glossary.lowerLegs)
        |> or (one Glossary.push)
        |> or (one Glossary.pull)
        |> or (one Glossary.core)
        |> endOneOf


exerciseById : Parts String
exerciseById =
    called "Exercise" |> knownAs Glossary.exercise


{-| A filter and your favourites only know its id, but an athlete sees the equipment itself.
-}
equipmentById : Parts String
equipmentById =
    called "Equipment" |> knownAs Glossary.equipment
