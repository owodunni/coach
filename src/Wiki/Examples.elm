module Wiki.Examples exposing (amrap, asPrescribed, chipper, emom, forTime, heavySet, intervals, introduction, repScheme, roundsWithRest, scaled, scores, takingTurns, triplet)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Timer.Format as Format exposing (Format(..))
import Wiki.Glossary as Glossary
import Wiki.Introduction exposing (Introduction)
import Wiki.Word as Word
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Library
import Workouts.Prescription exposing (Prescription)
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
    , withEveryKind = Workouts.Library.heavyFives
    , asPrescribed = asPrescribed
    , scaled = scaled
    , takingTurns = takingTurns
    , oneAfterTheOther =
        [ { takingTurns | rounds = ( ( heavySet, [] ), [] ) }
        , { takingTurns | rounds = ( ( thrusters, [] ), [] ) }
        ]
    , formats =
        [ ( Word.definition Glossary.forTime, forTime )
        , ( Word.definition Glossary.amrap, amrap )
        , ( Word.definition Glossary.roundsWithRest, roundsWithRest )
        , ( Word.definition Glossary.emom, emom )
        , ( Word.definition Glossary.intervals, intervals )
        ]
    , exercise = Exercises.toesToBar
    }


scores : List ( String, Block )
scores =
    [ ( "Warm-up", Block.unnamed WarmUp chipper )
    , ( "Skill block", Block.unnamed SkillBlock chipper )
    , ( "Strength with a load", Block.unnamed (Main Strength) takingTurns )
    ]
        ++ List.map
            (\( { title }, format ) -> ( title, Block.unnamed (Main Metcon) { chipper | format = format } ))
            introduction.formats


strengthInTwentyMinutes : Workout
strengthInTwentyMinutes =
    { id = "strength-in-twenty-minutes"
    , name = "Strength in 20 minutes"
    , blocks =
        ( Block.unnamed WarmUp { format = Amrap { seconds = 5 * 60 }, rounds = ( ( Set.reps 10 Exercises.airSquat, [] ), [] ) }
        , [ Block.unnamed (Main Strength) takingTurns ]
        )
    , video = Nothing
    , sources = []
    }


takingTurns : Prescription
takingTurns =
    { format = Emom { rounds = 5, everySeconds = 3 * 60 }
    , rounds = ( ( heavySet, [ thrusters ] ), [] )
    }


heavySet : Set
heavySet =
    Set.reps 5 Exercises.deadlift |> Set.lifting (Kilograms { men = 80, women = 55 })


thrusters : Set
thrusters =
    Set.reps 5 Exercises.thruster |> Set.lifting (Kilograms { men = 50, women = 35 })


repScheme : Prescription
repScheme =
    { format = ForTime { rounds = 3, capSeconds = 12 * 60 }
    , rounds = ( fewerEachTime 21, [ fewerEachTime 15, fewerEachTime 9 ] )
    }


fewerEachTime : Int -> ( Set, List Set )
fewerEachTime count =
    ( Set.reps count Exercises.thruster |> Set.lifting (Kilograms { men = 43, women = 30 })
    , [ Set.reps count Exercises.toesToBar ]
    )


chipper : Prescription
chipper =
    { format = ForTime { rounds = 1, capSeconds = 20 * 60 }
    , rounds =
        ( ( Set.reps 50 Exercises.airSquat
          , [ Set.reps 40 Exercises.sitUp
            , Set.reps 30 Exercises.pushUp
            , Set.reps 20 Exercises.boxJump
            , Set.reps 10 Exercises.burpee
            ]
          )
        , []
        )
    }


triplet : Prescription
triplet =
    { format = forTime
    , rounds =
        ( ( Set.doing (Meters (Set.forEveryone 400)) Exercises.run
          , [ Set.reps 21 Exercises.kettlebellSwing |> Set.lifting (Kilograms { men = 24, women = 16 })
            , Set.reps 12 Exercises.pullUp
            ]
          )
        , []
        )
    }


asPrescribed : BlockResult
asPrescribed =
    resultOf { time = 8 * 60 + 42, chosen = \_ -> Nothing }


scaled : BlockResult
scaled =
    resultOf
        { time = 9 * 60 + 15
        , chosen =
            \{ id, scalings } ->
                if id == Exercises.thruster.id then
                    Just (Scale "lighter")

                else
                    List.head scalings |> Maybe.map Scale
        }


resultOf : { time : Int, chosen : Exercise -> Maybe Change } -> BlockResult
resultOf { time, chosen } =
    { attempt = Attempt.start Exercises.all { option = \_ -> Nothing, change = chosen } (Block.unnamed (Main Metcon) repScheme)
    , score = Time time
    }


forTime : Format
forTime =
    ForTime { rounds = 3, capSeconds = 12 * 60 }


amrap : Format
amrap =
    Amrap { seconds = 12 * 60 }


roundsWithRest : Format
roundsWithRest =
    RoundsWithRest { rounds = 4, restSeconds = 90, capSeconds = 15 * 60 }


emom : Format
emom =
    Emom { rounds = 4, everySeconds = 60 }


intervals : Format
intervals =
    Format.tabata
