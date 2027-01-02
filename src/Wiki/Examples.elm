module Wiki.Examples exposing (amrap, amrapWithRest, asPrescribed, chances, chipper, emom, forTime, heavySet, intervals, introduction, ownPace, repScheme, scaled, scores, takingTurns, triplet)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Id
import NonEmpty
import Timer.Format as Format exposing (Format(..), TimedRounds(..))
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import Wiki.Glossary as Glossary
import Wiki.Introduction exposing (Introduction)
import Wiki.Word as Word
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Library
import Workouts.Prescription exposing (Prescription, Round)
import Workouts.Score exposing (Score(..))
import Workouts.Set as Set exposing (Load(..), Set, Target(..))
import Workouts.Workout exposing (Workout)


introduction : Introduction
introduction =
    { zoomedIn = strengthInTwentyMinutes
    , paths =
        [ [ Word.definition Glossary.workout
          , Word.definition Glossary.block
          , Word.definition Glossary.prescription
          , Word.definition Glossary.round
          , Word.definition Glossary.set
          , Word.definition Glossary.exercise
          ]
        , [ Word.definition Glossary.result
          , Word.definition Glossary.attempt
          , Word.definition Glossary.change
          ]
        ]
    , withEveryKind = withGoalAndCoolDown Workouts.Library.heavyFives
    , fromLibrary = Workouts.Library.heavyFives
    , asPrescribed = asPrescribed
    , scaled = scaled
    , takingTurns = takingTurns
    , restsThatDiffer = restsThatDiffer
    , oneAfterTheOther =
        [ { takingTurns | rounds = ( [ heavySet ], [] ) }
        , { takingTurns | rounds = ( [ thrusters ], [] ) }
        ]
    , formats =
        [ ( Word.definition Glossary.forTime, forTime )
        , ( Word.definition Glossary.amrap, amrap )
        , ( Word.definition Glossary.amrapWithRest, amrapWithRest )
        , ( Word.definition Glossary.ownPace, ownPace )
        , ( Word.definition Glossary.emom, emom )
        , ( Word.definition Glossary.intervals, intervals )
        ]
    , exercise = Exercises.toesToBar
    }


withGoalAndCoolDown : Workout -> Workout
withGoalAndCoolDown workout =
    { workout
        | name = workout.name ++ " with a cool-down"
        , blocks =
            workout.blocks
                |> NonEmpty.map
                    (\block ->
                        if block.kind == Main Metcon then
                            { block | goal = Just "5–7 rounds" }

                        else
                            block
                    )
                |> NonEmpty.add coolDown
    }


coolDown : Block
coolDown =
    Block.unnamed CoolDown
        { format = OwnPace EndedByAthlete { rounds = 1, rests = Format.noRest, capSeconds = 5 * 60 }
        , rounds = ( [ Set.doing (Meters (Set.forEveryone 400)) Exercises.run |> Set.withNote "easy", Set.reps 10 Exercises.hipHinge |> Set.withNote "slow" ], [] )
        }


scores : List ( String, Block )
scores =
    [ ( "Warm-up", Block.unnamed WarmUp chipper )
    , ( "Skill block", Block.unnamed SkillBlock chipper )
    , ( "Cool-down", Block.unnamed CoolDown chipper )
    , ( "Strength with a load", Block.unnamed (Main Strength) takingTurns )
    ]
        ++ List.map
            (\( { title }, format ) -> ( title, Block.unnamed (Main Metcon) { chipper | format = format } ))
            introduction.formats


chances : List ( String, WorkoutOfTheDay.Candidate )
chances =
    [ ( "Composed workout", { isComposed = True, hasSubstitute = False, needsFavourite = False } )
    , ( "With a substitute that the app put in", { isComposed = False, hasSubstitute = True, needsFavourite = False } )
    , ( "From the library, or your own", { isComposed = False, hasSubstitute = False, needsFavourite = False } )
    , ( "Composed workout with a favourite", { isComposed = True, hasSubstitute = False, needsFavourite = True } )
    , ( "From the library, or your own, with a favourite", { isComposed = False, hasSubstitute = False, needsFavourite = True } )
    ]


strengthInTwentyMinutes : Workout
strengthInTwentyMinutes =
    { id = Id.fromString "strength-in-twenty-minutes"
    , name = "Strength in 20 minutes"
    , blocks =
        ( Block.unnamed WarmUp { format = Amrap { seconds = 5 * 60 }, rounds = ( [ Set.reps 10 Exercises.airSquat ], [] ) }
        , [ Block.unnamed (Main Strength) takingTurns ]
        )
    , video = Nothing
    , sources = []
    , remix = Nothing
    }


takingTurns : Prescription
takingTurns =
    { format = Emom { rounds = 5, everySeconds = 3 * 60 }
    , rounds = ( [ heavySet, thrusters ], [] )
    }


heavySet : Set
heavySet =
    Set.reps 5 Exercises.deadlift |> Set.lifting (Kilograms { men = 80, women = 55 })


thrusters : Set
thrusters =
    Set.reps 5 Exercises.thruster |> Set.lifting (Kilograms { men = 50, women = 35 })


restsThatDiffer : Prescription
restsThatDiffer =
    { triplet | format = ForTime { rounds = 4, rests = ( 0, [ 120 ] ), capSeconds = 20 * 60 } }


repScheme : Prescription
repScheme =
    { format = ForTime { rounds = 3, rests = Format.noRest, capSeconds = 12 * 60 }
    , rounds = ( fewerEachTime 21, [ fewerEachTime 15, fewerEachTime 9 ] )
    }


fewerEachTime : Int -> Round
fewerEachTime count =
    [ Set.reps count Exercises.thruster |> Set.lifting (Kilograms { men = 43, women = 30 })
    , Set.reps count Exercises.toesToBar
    ]


chipper : Prescription
chipper =
    { format = ForTime { rounds = 1, rests = Format.noRest, capSeconds = 20 * 60 }
    , rounds =
        ( [ Set.reps 50 Exercises.airSquat
          , Set.reps 40 Exercises.sitUp
          , Set.reps 30 Exercises.pushUp
          , Set.reps 20 Exercises.boxJump
          , Set.reps 10 Exercises.burpee
          ]
        , []
        )
    }


triplet : Prescription
triplet =
    { format = forTime
    , rounds =
        ( [ Set.doing (Meters (Set.forEveryone 400)) Exercises.run
          , Set.reps 21 Exercises.kettlebellSwing |> Set.lifting (Kilograms { men = 24, women = 16 })
          , Set.reps 12 Exercises.pullUp
          ]
        , []
        )
    }


asPrescribed : BlockResult
asPrescribed =
    resultOf { time = 8 * 60 + 42, changes = [] }


scaled : BlockResult
scaled =
    resultOf
        { time = 9 * 60 + 15
        , changes = ( Exercises.thruster, Lighter ) :: (Exercises.toesToBar.scalings |> List.take 1 |> List.map (\how -> ( Exercises.toesToBar, Attempt.scaling how )))
        }


resultOf : { time : Int, changes : List ( Exercise, Change ) } -> BlockResult
resultOf { time, changes } =
    { attempt = Attempt.start (always Nothing) changes (Block.unnamed (Main Metcon) repScheme)
    , score = Time time
    }


forTime : Format
forTime =
    ForTime { rounds = 3, rests = Format.noRest, capSeconds = 12 * 60 }


amrap : Format
amrap =
    Amrap { seconds = 12 * 60 }


amrapWithRest : Format
amrapWithRest =
    AmrapWithRest { times = 5, workSeconds = 2 * 60, restSeconds = 60 }


ownPace : Format
ownPace =
    OwnPace EndedByAthlete { rounds = 4, rests = ( 90, [] ), capSeconds = 15 * 60 }


emom : Format
emom =
    Emom { rounds = 4, everySeconds = 60 }


intervals : Format
intervals =
    Format.tabata
