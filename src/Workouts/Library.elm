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
import Workouts.Style as Style
import Workouts.Workout exposing (Workout)


all : List Workout
all =
    List.map alone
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
    , cindy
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
alone block =
    { id = block.id, name = block.name, blocks = ( block, [] ), video = block.video, sources = block.sources, remix = Nothing }


heavyFives : Workout
heavyFives =
    { id = "heavy-fives"
    , name = "Heavy fives"
    , blocks = ( jacksAndSquats, [ hingePractice, heavyDeadlifts, burpeeEngine ] )
    , video = Nothing
    , sources = []
    , remix = Nothing
    }


barAndRope : Workout
barAndRope =
    { id = "bar-and-rope"
    , name = "Bar and rope"
    , blocks = ( squatAndClimb, [ scapPractice, slowPullUps, singleUnderPractice, ropeFinisher ] )
    , video = Nothing
    , sources = []
    , remix = Nothing
    }


everyRound : NonEmpty Set -> NonEmpty Round
everyRound sets =
    ( NonEmpty.toList sets, [] )


jacksAndSquats : Block
jacksAndSquats =
    { id = "jacks-and-squats"
    , name = "Jacks and squats"
    , kind = WarmUp
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 5 * 60 }
        , rounds =
            everyRound
                ( Set.reps 20 Exercises.jumpingJack
                , [ Set.reps 10 Exercises.airSquat
                  , Set.reps 5 Exercises.pushUp
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


squatAndClimb : Block
squatAndClimb =
    { id = "squat-and-climb"
    , name = "Squat and climb"
    , kind = WarmUp
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 4 * 60 }
        , rounds =
            everyRound
                ( Set.reps 10 Exercises.airSquat
                , [ Set.reps 10 Exercises.mountainClimber
                  , Set.reps 5 Exercises.pushUp
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


hingePractice : Block
hingePractice =
    { id = "hinge-practice"
    , name = "Hinge practice"
    , kind = SkillBlock
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Emom { rounds = 4, everySeconds = 60 }
        , rounds =
            everyRound ( Set.reps 10 Exercises.hipHinge, [] )
        }
    , goal = Nothing
    , pairings = [ "heavy-deadlifts" ]
    , video = Nothing
    , sources = []
    }


scapPractice : Block
scapPractice =
    { id = "scap-practice"
    , name = "Hanging practice"
    , kind = SkillBlock
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Emom { rounds = 3, everySeconds = 60 }
        , rounds =
            everyRound ( Set.reps 8 Exercises.scapPullUp, [] )
        }
    , goal = Nothing
    , pairings = [ "slow-pull-ups" ]
    , video = Nothing
    , sources = []
    }


singleUnderPractice : Block
singleUnderPractice =
    { id = "single-under-practice"
    , name = "Rope practice"
    , kind = SkillBlock
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Emom { rounds = 3, everySeconds = 60 }
        , rounds =
            everyRound ( Set.reps 40 Exercises.singleUnder, [] )
        }
    , goal = Nothing
    , pairings = [ "rope-finisher" ]
    , video = Nothing
    , sources = []
    }


heavyDeadlifts : Block
heavyDeadlifts =
    { id = "heavy-deadlifts"
    , name = "Heavy deadlifts"
    , kind = Main Strength
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Emom { rounds = 5, everySeconds = 2 * 60 }
        , rounds =
            everyRound ( Set.reps 5 Exercises.deadlift |> Set.lifting Heavy, [] )
        }
    , goal = Nothing
    , pairings = [ "burpee-engine" ]
    , video = Nothing
    , sources = []
    }


slowPullUps : Block
slowPullUps =
    { id = "slow-pull-ups"
    , name = "Slow pull-ups"
    , kind = Main Strength
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = OwnPace { rounds = 4, rests = ( 90, [] ), capSeconds = 8 * 60 }
        , rounds =
            everyRound ( Set.reps 5 Exercises.pullUp |> Set.withNote "slow", [] )
        }
    , goal = Nothing
    , pairings = [ "rope-finisher" ]
    , video = Nothing
    , sources = []
    }


slowPushUps : Block
slowPushUps =
    { id = "slow-push-ups"
    , name = "Slow push-ups"
    , kind = Main Strength
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = OwnPace { rounds = 4, rests = ( 60, [] ), capSeconds = 6 * 60 }
        , rounds =
            everyRound ( Set.reps 8 Exercises.pushUp |> Set.withNote "slow", [] )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


gobletStrength : Block
gobletStrength =
    { id = "goblet-strength"
    , name = "Goblet strength"
    , kind = Main Strength
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = OwnPace { rounds = 4, rests = ( 90, [] ), capSeconds = 9 * 60 }
        , rounds =
            everyRound ( Set.reps 8 Exercises.gobletSquat |> Set.lifting Heavy, [] )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


burpeeEngine : Block
burpeeEngine =
    { id = "burpee-engine"
    , name = "Burpee engine"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 10 * 60 }
        , rounds =
            everyRound
                ( Set.reps 8 Exercises.burpee
                , [ Set.reps 12 Exercises.sitUp
                  , Set.reps 16 Exercises.lunge
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


ropeFinisher : Block
ropeFinisher =
    { id = "rope-finisher"
    , name = "Rope finisher"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 4, rests = Format.noRest, capSeconds = 10 * 60 }
        , rounds =
            everyRound
                ( Set.reps 30 Exercises.doubleUnder
                , [ Set.reps 15 Exercises.airSquat
                  , Set.reps 10 Exercises.pushUp
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


cindy : Block
cindy =
    { id = "cindy"
    , name = "Cindy"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 20 * 60 }
        , rounds =
            everyRound
                ( Set.reps 5 Exercises.pullUp
                , [ Set.reps 10 Exercises.pushUp
                  , Set.reps 15 Exercises.airSquat
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "scap-practice" ]
    , video = Nothing
    , sources = []
    }


livingRoom : Block
livingRoom =
    { id = "living-room"
    , name = "Living room"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 12 * 60 }
        , rounds =
            everyRound
                ( Set.reps 8 Exercises.burpee
                , [ Set.reps 12 Exercises.pushUp
                  , Set.reps 16 Exercises.airSquat
                  , Set.reps 20 Exercises.sitUp
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "heavy-deadlifts" ]
    , video = Nothing
    , sources = []
    }


fran : Block
fran =
    { id = "fran"
    , name = "Fran"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 3, rests = Format.noRest, capSeconds = 10 * 60 }
        , rounds =
            NonEmpty.map (\reps -> [ Set.reps reps Exercises.thruster |> Set.lifting (Kilograms { men = 43, women = 30 }), Set.reps reps Exercises.pullUp ]) ( 21, [ 15, 9 ] )
        }
    , goal = Nothing
    , pairings = [ "scap-practice" ]
    , video = Nothing
    , sources = []
    }


squatTabata : Block
squatTabata =
    { id = "squat-tabata"
    , name = "Squat Tabata"
    , kind = Main Metcon
    , style = Style.Tabata
    , company = Solo
    , prescription =
        { format = Format.tabata
        , rounds =
            everyRound ( Set.doing AsManyAsYouCan Exercises.airSquat, [] )
        }
    , goal = Nothing
    , pairings = [ "slow-pull-ups", "slow-push-ups" ]
    , video = Nothing
    , sources = []
    }


helen : Block
helen =
    { id = "helen"
    , name = "Helen"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 3, rests = Format.noRest, capSeconds = 15 * 60 }
        , rounds =
            everyRound
                ( Set.doing (Meters (Set.forEveryone 400)) Exercises.run
                , [ Set.reps 21 Exercises.kettlebellSwing |> Set.lifting (Kilograms { men = 24, women = 16 })
                  , Set.reps 12 Exercises.pullUp
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "scap-practice" ]
    , video = Nothing
    , sources = []
    }


outAndBack : Block
outAndBack =
    { id = "out-and-back"
    , name = "Out and back"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 5, rests = Format.noRest, capSeconds = 25 * 60 }
        , rounds =
            everyRound
                ( Set.doing (Meters (Set.forEveryone 400)) Exercises.run
                , [ Set.reps 15 Exercises.airSquat
                  , Set.reps 10 Exercises.pushUp
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "slow-push-ups", "goblet-strength" ]
    , video = Nothing
    , sources = []
    }


annie : Block
annie =
    { id = "annie"
    , name = "Annie"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 5, rests = Format.noRest, capSeconds = 12 * 60 }
        , rounds =
            NonEmpty.map (\reps -> [ Set.reps reps Exercises.doubleUnder, Set.reps reps Exercises.sitUp ]) ( 50, [ 40, 30, 20, 10 ] )
        }
    , goal = Nothing
    , pairings = [ "single-under-practice" ]
    , video = Nothing
    , sources = []
    }


onTheMinute : Block
onTheMinute =
    { id = "on-the-minute"
    , name = "On the minute"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Emom { rounds = 10, everySeconds = 60 }
        , rounds =
            everyRound ( Set.reps 6 Exercises.burpee, [ Set.reps 10 Exercises.airSquat ] )
        }
    , goal = Nothing
    , pairings = [ "goblet-strength" ]
    , video = Nothing
    , sources = []
    }


angie : Block
angie =
    { id = "angie"
    , name = "Angie"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 1, rests = Format.noRest, capSeconds = 30 * 60 }
        , rounds =
            everyRound
                ( Set.reps 100 Exercises.pullUp
                , [ Set.reps 100 Exercises.pushUp
                  , Set.reps 100 Exercises.sitUp
                  , Set.reps 100 Exercises.airSquat
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "scap-practice" ]
    , video = Nothing
    , sources = []
    }


bellRinger : Block
bellRinger =
    { id = "bell-ringer"
    , name = "Bell ringer"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 15 * 60 }
        , rounds =
            everyRound
                ( Set.reps 15 Exercises.kettlebellSwing
                , [ Set.reps 10 Exercises.gobletSquat
                  , Set.reps 5 Exercises.burpee
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


chelsea : Block
chelsea =
    { id = "chelsea"
    , name = "Chelsea"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Emom { rounds = 30, everySeconds = 60 }
        , rounds =
            everyRound
                ( Set.reps 5 Exercises.pullUp
                , [ Set.reps 10 Exercises.pushUp
                  , Set.reps 15 Exercises.airSquat
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "scap-practice" ]
    , video = Nothing
    , sources = []
    }


coreForty : Block
coreForty =
    { id = "core-forty"
    , name = "Core forty"
    , kind = Main Metcon
    , style = Style.Hiit
    , company = Solo
    , prescription =
        { format = Intervals { rounds = 10, workSeconds = 40, restSeconds = 20 }
        , rounds =
            ( [ Set.doing (Seconds 40) Exercises.plank ], [ [ Set.doing (Seconds 40) Exercises.mountainClimber ] ] )
        }
    , goal = Nothing
    , pairings = [ "heavy-deadlifts", "slow-push-ups" ]
    , video = Nothing
    , sources = []
    }


grace : Block
grace =
    { id = "grace"
    , name = "Grace"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 1, rests = Format.noRest, capSeconds = 8 * 60 }
        , rounds =
            everyRound ( Set.reps 30 Exercises.cleanAndJerk |> Set.lifting (Kilograms { men = 61, women = 43 }), [] )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


boxOffice : Block
boxOffice =
    { id = "box-office"
    , name = "Box office"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Amrap { seconds = 10 * 60 }
        , rounds =
            everyRound
                ( Set.reps 10 Exercises.boxJump
                , [ Set.reps 10 Exercises.pushUp
                  , Set.reps 10 Exercises.sitUp
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "heavy-deadlifts", "goblet-strength" ]
    , video = Nothing
    , sources = []
    }


dumbbellDevil : Block
dumbbellDevil =
    { id = "dumbbell-devil"
    , name = "Dumbbell devil"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 4, rests = Format.noRest, capSeconds = 16 * 60 }
        , rounds =
            everyRound
                ( Set.reps 20 Exercises.dumbbellSnatch
                , [ Set.reps 10 Exercises.devilsPress
                  , Set.reps 20 Exercises.lunge
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


heavyAir : Block
heavyAir =
    { id = "heavy-air"
    , name = "Heavy air"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = Emom { rounds = 12, everySeconds = 60 }
        , rounds =
            everyRound ( Set.reps 5 Exercises.deadlift |> Set.lifting (Kilograms { men = 100, women = 70 }), [ Set.reps 5 Exercises.toesToBar ] )
        }
    , goal = Nothing
    , pairings = [ "hinge-practice" ]
    , video = Nothing
    , sources = []
    }


hotelHallway : Block
hotelHallway =
    { id = "hotel-hallway"
    , name = "Hotel hallway"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = Solo
    , prescription =
        { format = ForTime { rounds = 4, rests = Format.noRest, capSeconds = 10 * 60 }
        , rounds =
            everyRound
                ( Set.reps 30 Exercises.jumpingJack
                , [ Set.reps 20 Exercises.lunge
                  , Set.reps 10 Exercises.burpee
                  ]
                )
        }
    , goal = Nothing
    , pairings = [ "slow-push-ups", "slow-pull-ups" ]
    , video = Nothing
    , sources = []
    }


youGoIGo : Block
youGoIGo =
    { id = "you-go-i-go"
    , name = "You go, I go"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = WithPartner
    , prescription =
        { format = Amrap { seconds = 20 * 60 }
        , rounds =
            everyRound
                ( Set.reps 10 Exercises.burpee |> Set.withNote "then switch"
                , [ Set.reps 20 Exercises.airSquat |> Set.withNote "then switch"
                  , Set.reps 20 Exercises.sitUp |> Set.withNote "then switch"
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


holdTheLine : Block
holdTheLine =
    { id = "hold-the-line"
    , name = "Hold the line"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = WithPartner
    , prescription =
        { format = ForTime { rounds = 3, rests = Format.noRest, capSeconds = 20 * 60 }
        , rounds =
            everyRound
                ( Set.reps 40 Exercises.pushUp |> Set.withNote "shared, partner holds a plank"
                , [ Set.reps 60 Exercises.airSquat |> Set.withNote "shared"
                  , Set.reps 40 Exercises.lunge |> Set.withNote "shared"
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


quickPair : Block
quickPair =
    { id = "quick-pair"
    , name = "Quick pair"
    , kind = Main Metcon
    , style = Style.Hiit
    , company = WithPartner
    , prescription =
        { format = Intervals { rounds = 10, workSeconds = 30, restSeconds = 30 }
        , rounds =
            everyRound ( Set.doing AsManyAsYouCan Exercises.burpee |> Set.withNote "partner rests", [] )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


passTheBell : Block
passTheBell =
    { id = "pass-the-bell"
    , name = "Pass the bell"
    , kind = Main Metcon
    , style = Style.CrossFit
    , company = WithPartner
    , prescription =
        { format = Amrap { seconds = 16 * 60 }
        , rounds =
            everyRound
                ( Set.reps 30 Exercises.kettlebellSwing |> Set.withNote "shared"
                , [ Set.reps 20 Exercises.gobletSquat |> Set.withNote "shared"
                  , Set.doing (Meters (Set.forEveryone 200)) Exercises.run |> Set.withNote "together"
                  ]
                )
        }
    , goal = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }
