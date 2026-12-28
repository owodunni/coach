module Workouts.Library exposing (all, blocks, heavyFives)

{-| What a new install starts with, until it has downloaded the library. `docs/server.md` says how
to add to that.
-}

import Exercises.Library as Exercises
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..))
import Workouts.Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Prescription exposing (Round)
import Workouts.Set as Set exposing (Load(..), Set, Target(..))
import Workouts.Style as Style exposing (Style)
import Workouts.Workout exposing (Workout)


all : List Workout
all =
    List.map alone metcons
        ++ [ heavyFives, barAndRope ]


blocks : List Block
blocks =
    [ jacksAndSquats
    , squatAndClimb
    , hingePractice
    , scapPractice
    , singleUnderPractice
    , heavyDeadlifts
    , slowPullUps
    , slowPushUps
    , gobletStrength
    , burpeeEngine
    , ropeFinisher
    ]
        ++ metcons


metcons : List Block
metcons =
    [ cindy
    , livingRoom
    , fran
    , squatTabata
    , helen
    , outAndBack
    , annie
    , onTheMinute
    , angie
    , bellRinger
    , chelsea
    , coreForty
    , grace
    , boxOffice
    , dumbbellDevil
    , heavyAir
    , hotelHallway
    , youGoIGo
    , holdTheLine
    , quickPair
    , passTheBell
    ]


alone : Block -> Workout
alone only =
    workout only.id only.name ( only, [] )


heavyFives : Workout
heavyFives =
    workout "heavy-fives" "Heavy fives" ( jacksAndSquats, [ hingePractice, heavyDeadlifts, burpeeEngine ] )


barAndRope : Workout
barAndRope =
    workout "bar-and-rope" "Bar and rope" ( squatAndClimb, [ scapPractice, slowPullUps, singleUnderPractice, ropeFinisher ] )


workout : String -> String -> NonEmpty Block -> Workout
workout id name arranged =
    { id = id, name = name, blocks = arranged, video = Nothing, sources = [], remix = Nothing }


block : String -> String -> Kind -> Format -> NonEmpty Round -> Block
block id name kind format rounds =
    { id = id, name = name, kind = kind, style = Style.CrossFit, company = Solo, prescription = { format = format, rounds = rounds }, goal = Nothing, pairings = [], video = Nothing, sources = [] }


inStyle : Style -> Block -> Block
inStyle style given =
    { given | style = style }


forPartners : Block -> Block
forPartners given =
    { given | company = WithPartner }


pairedWith : List String -> Block -> Block
pairedWith ids given =
    { given | pairings = ids }


everyRound : NonEmpty Set -> NonEmpty Round
everyRound sets =
    ( NonEmpty.toList sets, [] )


jacksAndSquats : Block
jacksAndSquats =
    block "jacks-and-squats"
        "Jacks and squats"
        WarmUp
        (Amrap { seconds = 5 * 60 })
        (everyRound
            ( Set.reps 20 Exercises.jumpingJack
            , [ Set.reps 10 Exercises.airSquat
              , Set.reps 5 Exercises.pushUp
              ]
            )
        )


squatAndClimb : Block
squatAndClimb =
    block "squat-and-climb"
        "Squat and climb"
        WarmUp
        (Amrap { seconds = 4 * 60 })
        (everyRound
            ( Set.reps 10 Exercises.airSquat
            , [ Set.reps 10 Exercises.mountainClimber
              , Set.reps 5 Exercises.pushUp
              ]
            )
        )


hingePractice : Block
hingePractice =
    block "hinge-practice"
        "Hinge practice"
        SkillBlock
        (Emom { rounds = 4, everySeconds = 60 })
        (everyRound ( Set.reps 10 Exercises.hipHinge, [] ))
        |> pairedWith [ "heavy-deadlifts" ]


scapPractice : Block
scapPractice =
    block "scap-practice"
        "Hanging practice"
        SkillBlock
        (Emom { rounds = 3, everySeconds = 60 })
        (everyRound ( Set.reps 8 Exercises.scapPullUp, [] ))
        |> pairedWith [ "slow-pull-ups" ]


singleUnderPractice : Block
singleUnderPractice =
    block "single-under-practice"
        "Rope practice"
        SkillBlock
        (Emom { rounds = 3, everySeconds = 60 })
        (everyRound ( Set.reps 40 Exercises.singleUnder, [] ))
        |> pairedWith [ "rope-finisher" ]


heavyDeadlifts : Block
heavyDeadlifts =
    block "heavy-deadlifts"
        "Heavy deadlifts"
        (Main Strength)
        (Emom { rounds = 5, everySeconds = 2 * 60 })
        (everyRound ( Set.reps 5 Exercises.deadlift |> Set.lifting Heavy, [] ))
        |> pairedWith [ "burpee-engine" ]


slowPullUps : Block
slowPullUps =
    block "slow-pull-ups"
        "Slow pull-ups"
        (Main Strength)
        (OwnPace { rounds = 4, rests = ( 90, [] ), capSeconds = 8 * 60 })
        (everyRound ( Set.reps 5 Exercises.pullUp |> Set.withNote "slow", [] ))
        |> pairedWith [ "rope-finisher" ]


slowPushUps : Block
slowPushUps =
    block "slow-push-ups"
        "Slow push-ups"
        (Main Strength)
        (OwnPace { rounds = 4, rests = ( 60, [] ), capSeconds = 6 * 60 })
        (everyRound ( Set.reps 8 Exercises.pushUp |> Set.withNote "slow", [] ))


gobletStrength : Block
gobletStrength =
    block "goblet-strength"
        "Goblet strength"
        (Main Strength)
        (OwnPace { rounds = 4, rests = ( 90, [] ), capSeconds = 9 * 60 })
        (everyRound ( Set.reps 8 Exercises.gobletSquat |> Set.lifting Heavy, [] ))


burpeeEngine : Block
burpeeEngine =
    block "burpee-engine"
        "Burpee engine"
        (Main Metcon)
        (Amrap { seconds = 10 * 60 })
        (everyRound
            ( Set.reps 8 Exercises.burpee
            , [ Set.reps 12 Exercises.sitUp
              , Set.reps 16 Exercises.lunge
              ]
            )
        )


ropeFinisher : Block
ropeFinisher =
    block "rope-finisher"
        "Rope finisher"
        (Main Metcon)
        (ForTime { rounds = 4, rests = Format.noRest, capSeconds = 10 * 60 })
        (everyRound
            ( Set.reps 30 Exercises.doubleUnder
            , [ Set.reps 15 Exercises.airSquat
              , Set.reps 10 Exercises.pushUp
              ]
            )
        )


cindy : Block
cindy =
    block "cindy"
        "Cindy"
        (Main Metcon)
        (Amrap { seconds = 20 * 60 })
        (everyRound
            ( Set.reps 5 Exercises.pullUp
            , [ Set.reps 10 Exercises.pushUp
              , Set.reps 15 Exercises.airSquat
              ]
            )
        )
        |> pairedWith [ "scap-practice" ]


livingRoom : Block
livingRoom =
    block "living-room"
        "Living room"
        (Main Metcon)
        (Amrap { seconds = 12 * 60 })
        (everyRound
            ( Set.reps 8 Exercises.burpee
            , [ Set.reps 12 Exercises.pushUp
              , Set.reps 16 Exercises.airSquat
              , Set.reps 20 Exercises.sitUp
              ]
            )
        )
        |> pairedWith [ "heavy-deadlifts" ]


fran : Block
fran =
    block "fran"
        "Fran"
        (Main Metcon)
        (ForTime { rounds = 3, rests = Format.noRest, capSeconds = 10 * 60 })
        (NonEmpty.map (\reps -> [ Set.reps reps Exercises.thruster |> Set.lifting (Kilograms { men = 43, women = 30 }), Set.reps reps Exercises.pullUp ]) ( 21, [ 15, 9 ] ))
        |> pairedWith [ "scap-practice" ]


squatTabata : Block
squatTabata =
    block "squat-tabata"
        "Squat Tabata"
        (Main Metcon)
        Format.tabata
        (everyRound ( Set.doing AsManyAsYouCan Exercises.airSquat, [] ))
        |> inStyle Style.Tabata
        |> pairedWith [ "slow-pull-ups", "slow-push-ups" ]


helen : Block
helen =
    block "helen"
        "Helen"
        (Main Metcon)
        (ForTime { rounds = 3, rests = Format.noRest, capSeconds = 15 * 60 })
        (everyRound
            ( Set.doing (Meters (Set.forEveryone 400)) Exercises.run
            , [ Set.reps 21 Exercises.kettlebellSwing |> Set.lifting (Kilograms { men = 24, women = 16 })
              , Set.reps 12 Exercises.pullUp
              ]
            )
        )
        |> pairedWith [ "scap-practice" ]


outAndBack : Block
outAndBack =
    block "out-and-back"
        "Out and back"
        (Main Metcon)
        (ForTime { rounds = 5, rests = Format.noRest, capSeconds = 25 * 60 })
        (everyRound
            ( Set.doing (Meters (Set.forEveryone 400)) Exercises.run
            , [ Set.reps 15 Exercises.airSquat
              , Set.reps 10 Exercises.pushUp
              ]
            )
        )
        |> pairedWith [ "slow-push-ups", "goblet-strength" ]


annie : Block
annie =
    block "annie"
        "Annie"
        (Main Metcon)
        (ForTime { rounds = 5, rests = Format.noRest, capSeconds = 12 * 60 })
        (NonEmpty.map (\reps -> [ Set.reps reps Exercises.doubleUnder, Set.reps reps Exercises.sitUp ]) ( 50, [ 40, 30, 20, 10 ] ))
        |> pairedWith [ "single-under-practice" ]


onTheMinute : Block
onTheMinute =
    block "on-the-minute"
        "On the minute"
        (Main Metcon)
        (Emom { rounds = 10, everySeconds = 60 })
        (everyRound ( Set.reps 6 Exercises.burpee, [ Set.reps 10 Exercises.airSquat ] ))
        |> pairedWith [ "goblet-strength" ]


angie : Block
angie =
    block "angie"
        "Angie"
        (Main Metcon)
        (ForTime { rounds = 1, rests = Format.noRest, capSeconds = 30 * 60 })
        (everyRound
            ( Set.reps 100 Exercises.pullUp
            , [ Set.reps 100 Exercises.pushUp
              , Set.reps 100 Exercises.sitUp
              , Set.reps 100 Exercises.airSquat
              ]
            )
        )
        |> pairedWith [ "scap-practice" ]


bellRinger : Block
bellRinger =
    block "bell-ringer"
        "Bell ringer"
        (Main Metcon)
        (Amrap { seconds = 15 * 60 })
        (everyRound
            ( Set.reps 15 Exercises.kettlebellSwing
            , [ Set.reps 10 Exercises.gobletSquat
              , Set.reps 5 Exercises.burpee
              ]
            )
        )


chelsea : Block
chelsea =
    block "chelsea"
        "Chelsea"
        (Main Metcon)
        (Emom { rounds = 30, everySeconds = 60 })
        (everyRound
            ( Set.reps 5 Exercises.pullUp
            , [ Set.reps 10 Exercises.pushUp
              , Set.reps 15 Exercises.airSquat
              ]
            )
        )
        |> pairedWith [ "scap-practice" ]


coreForty : Block
coreForty =
    block "core-forty"
        "Core forty"
        (Main Metcon)
        (Intervals { rounds = 10, workSeconds = 40, restSeconds = 20 })
        ( [ Set.doing (Seconds 40) Exercises.plank ], [ [ Set.doing (Seconds 40) Exercises.mountainClimber ] ] )
        |> inStyle Style.Hiit
        |> pairedWith [ "heavy-deadlifts", "slow-push-ups" ]


grace : Block
grace =
    block "grace"
        "Grace"
        (Main Metcon)
        (ForTime { rounds = 1, rests = Format.noRest, capSeconds = 8 * 60 })
        (everyRound ( Set.reps 30 Exercises.cleanAndJerk |> Set.lifting (Kilograms { men = 61, women = 43 }), [] ))


boxOffice : Block
boxOffice =
    block "box-office"
        "Box office"
        (Main Metcon)
        (Amrap { seconds = 10 * 60 })
        (everyRound
            ( Set.reps 10 Exercises.boxJump
            , [ Set.reps 10 Exercises.pushUp
              , Set.reps 10 Exercises.sitUp
              ]
            )
        )
        |> pairedWith [ "heavy-deadlifts", "goblet-strength" ]


dumbbellDevil : Block
dumbbellDevil =
    block "dumbbell-devil"
        "Dumbbell devil"
        (Main Metcon)
        (ForTime { rounds = 4, rests = Format.noRest, capSeconds = 16 * 60 })
        (everyRound
            ( Set.reps 20 Exercises.dumbbellSnatch
            , [ Set.reps 10 Exercises.devilsPress
              , Set.reps 20 Exercises.lunge
              ]
            )
        )


heavyAir : Block
heavyAir =
    block "heavy-air"
        "Heavy air"
        (Main Metcon)
        (Emom { rounds = 12, everySeconds = 60 })
        (everyRound ( Set.reps 5 Exercises.deadlift |> Set.lifting (Kilograms { men = 100, women = 70 }), [ Set.reps 5 Exercises.toesToBar ] ))
        |> pairedWith [ "hinge-practice" ]


hotelHallway : Block
hotelHallway =
    block "hotel-hallway"
        "Hotel hallway"
        (Main Metcon)
        (ForTime { rounds = 4, rests = Format.noRest, capSeconds = 10 * 60 })
        (everyRound
            ( Set.reps 30 Exercises.jumpingJack
            , [ Set.reps 20 Exercises.lunge
              , Set.reps 10 Exercises.burpee
              ]
            )
        )
        |> pairedWith [ "slow-push-ups", "slow-pull-ups" ]


youGoIGo : Block
youGoIGo =
    block "you-go-i-go"
        "You go, I go"
        (Main Metcon)
        (Amrap { seconds = 20 * 60 })
        (everyRound
            ( Set.reps 10 Exercises.burpee |> Set.withNote "then switch"
            , [ Set.reps 20 Exercises.airSquat |> Set.withNote "then switch"
              , Set.reps 20 Exercises.sitUp |> Set.withNote "then switch"
              ]
            )
        )
        |> forPartners


holdTheLine : Block
holdTheLine =
    block "hold-the-line"
        "Hold the line"
        (Main Metcon)
        (ForTime { rounds = 3, rests = Format.noRest, capSeconds = 20 * 60 })
        (everyRound
            ( Set.reps 40 Exercises.pushUp |> Set.withNote "shared, partner holds a plank"
            , [ Set.reps 60 Exercises.airSquat |> Set.withNote "shared"
              , Set.reps 40 Exercises.lunge |> Set.withNote "shared"
              ]
            )
        )
        |> forPartners


quickPair : Block
quickPair =
    block "quick-pair"
        "Quick pair"
        (Main Metcon)
        (Intervals { rounds = 10, workSeconds = 30, restSeconds = 30 })
        (everyRound ( Set.doing AsManyAsYouCan Exercises.burpee |> Set.withNote "partner rests", [] ))
        |> inStyle Style.Hiit
        |> forPartners


passTheBell : Block
passTheBell =
    block "pass-the-bell"
        "Pass the bell"
        (Main Metcon)
        (Amrap { seconds = 16 * 60 })
        (everyRound
            ( Set.reps 30 Exercises.kettlebellSwing |> Set.withNote "shared"
            , [ Set.reps 20 Exercises.gobletSquat |> Set.withNote "shared"
              , Set.doing (Meters (Set.forEveryone 200)) Exercises.run |> Set.withNote "together"
              ]
            )
        )
        |> forPartners
