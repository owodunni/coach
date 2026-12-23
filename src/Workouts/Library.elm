module Workouts.Library exposing (all, find)

import Exercises.Library as Exercises
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..))
import Workouts.Block exposing (MainBlock, MainKind(..))
import Workouts.Prescription exposing (Round)
import Workouts.Set as Set exposing (Load(..), Target(..))
import Workouts.Workout exposing (Company(..), Workout)


all : List Workout
all =
    [ { id = "cindy"
      , name = "Cindy"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Amrap { seconds = 20 * 60 })
                (everyRound
                    ( Set.reps 5 Exercises.pullUp
                    , [ Set.reps 10 Exercises.pushUp
                      , Set.reps 15 Exercises.airSquat
                      ]
                    )
                )
      }
    , { id = "living-room"
      , name = "Living room"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Amrap { seconds = 12 * 60 })
                (everyRound
                    ( Set.reps 8 Exercises.burpee
                    , [ Set.reps 12 Exercises.pushUp
                      , Set.reps 16 Exercises.airSquat
                      , Set.reps 20 Exercises.sitUp
                      ]
                    )
                )
      }
    , { id = "fran"
      , name = "Fran"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 3, capSeconds = 10 * 60 })
                (NonEmpty.map (\reps -> ( Set.reps reps Exercises.thruster |> Set.lifting (Kilograms { men = 43, women = 30 }), [ Set.reps reps Exercises.pullUp ] )) ( 21, [ 15, 9 ] ))
      }
    , { id = "squat-tabata"
      , name = "Squat Tabata"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon Format.tabata
                (everyRound ( Set.doing AsManyAsYouCan Exercises.airSquat, [] ))
      }
    , { id = "helen"
      , name = "Helen"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 3, capSeconds = 15 * 60 })
                (everyRound
                    ( Set.doing (Meters 400) Exercises.run
                    , [ Set.reps 21 Exercises.kettlebellSwing |> Set.lifting (Kilograms { men = 24, women = 16 })
                      , Set.reps 12 Exercises.pullUp
                      ]
                    )
                )
      }
    , { id = "out-and-back"
      , name = "Out and back"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 5, capSeconds = 25 * 60 })
                (everyRound
                    ( Set.doing (Meters 400) Exercises.run
                    , [ Set.reps 15 Exercises.airSquat
                      , Set.reps 10 Exercises.pushUp
                      ]
                    )
                )
      }
    , { id = "annie"
      , name = "Annie"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 5, capSeconds = 12 * 60 })
                (NonEmpty.map (\reps -> ( Set.reps reps Exercises.doubleUnder, [ Set.reps reps Exercises.sitUp ] )) ( 50, [ 40, 30, 20, 10 ] ))
      }
    , { id = "on-the-minute"
      , name = "On the minute"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Emom { rounds = 10, everySeconds = 60 })
                (everyRound ( Set.reps 6 Exercises.burpee, [ Set.reps 10 Exercises.airSquat ] ))
      }
    , { id = "angie"
      , name = "Angie"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 1, capSeconds = 30 * 60 })
                (everyRound
                    ( Set.reps 100 Exercises.pullUp
                    , [ Set.reps 100 Exercises.pushUp
                      , Set.reps 100 Exercises.sitUp
                      , Set.reps 100 Exercises.airSquat
                      ]
                    )
                )
      }
    , { id = "bell-ringer"
      , name = "Bell ringer"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Amrap { seconds = 15 * 60 })
                (everyRound
                    ( Set.reps 15 Exercises.kettlebellSwing
                    , [ Set.reps 10 Exercises.gobletSquat
                      , Set.reps 5 Exercises.burpee
                      ]
                    )
                )
      }
    , { id = "chelsea"
      , name = "Chelsea"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Emom { rounds = 30, everySeconds = 60 })
                (everyRound
                    ( Set.reps 5 Exercises.pullUp
                    , [ Set.reps 10 Exercises.pushUp
                      , Set.reps 15 Exercises.airSquat
                      ]
                    )
                )
      }
    , { id = "core-forty"
      , name = "Core forty"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Intervals { rounds = 10, workSeconds = 40, restSeconds = 20 })
                ( ( Set.doing (Seconds 40) Exercises.plank, [] ), [ ( Set.doing (Seconds 40) Exercises.mountainClimber, [] ) ] )
      }
    , { id = "grace"
      , name = "Grace"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 1, capSeconds = 8 * 60 })
                (everyRound ( Set.reps 30 Exercises.cleanAndJerk |> Set.lifting (Kilograms { men = 61, women = 43 }), [] ))
      }
    , { id = "box-office"
      , name = "Box office"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Amrap { seconds = 10 * 60 })
                (everyRound
                    ( Set.reps 10 Exercises.boxJump
                    , [ Set.reps 10 Exercises.pushUp
                      , Set.reps 10 Exercises.sitUp
                      ]
                    )
                )
      }
    , { id = "dumbbell-devil"
      , name = "Dumbbell devil"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 4, capSeconds = 16 * 60 })
                (everyRound
                    ( Set.reps 20 Exercises.dumbbellSnatch
                    , [ Set.reps 10 Exercises.devilsPress
                      , Set.reps 20 Exercises.lunge
                      ]
                    )
                )
      }
    , { id = "heavy-air"
      , name = "Heavy air"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (Emom { rounds = 12, everySeconds = 60 })
                (everyRound ( Set.reps 5 Exercises.deadlift |> Set.lifting (Kilograms { men = 100, women = 70 }), [ Set.reps 5 Exercises.toesToBar ] ))
      }
    , { id = "hotel-hallway"
      , name = "Hotel hallway"
      , company = Solo
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 4, capSeconds = 10 * 60 })
                (everyRound
                    ( Set.reps 30 Exercises.jumpingJack
                    , [ Set.reps 20 Exercises.lunge
                      , Set.reps 10 Exercises.burpee
                      ]
                    )
                )
      }
    , { id = "you-go-i-go"
      , name = "You go, I go"
      , company = WithPartner
      , warmUp = Nothing
      , mainBlocks =
            metcon (Amrap { seconds = 20 * 60 })
                (everyRound
                    ( Set.reps 10 Exercises.burpee |> Set.withNote "then switch"
                    , [ Set.reps 20 Exercises.airSquat |> Set.withNote "then switch"
                      , Set.reps 20 Exercises.sitUp |> Set.withNote "then switch"
                      ]
                    )
                )
      }
    , { id = "hold-the-line"
      , name = "Hold the line"
      , company = WithPartner
      , warmUp = Nothing
      , mainBlocks =
            metcon (ForTime { rounds = 3, capSeconds = 20 * 60 })
                (everyRound
                    ( Set.reps 40 Exercises.pushUp |> Set.withNote "shared, partner holds a plank"
                    , [ Set.reps 60 Exercises.airSquat |> Set.withNote "shared"
                      , Set.reps 40 Exercises.lunge |> Set.withNote "shared"
                      ]
                    )
                )
      }
    , { id = "quick-pair"
      , name = "Quick pair"
      , company = WithPartner
      , warmUp = Nothing
      , mainBlocks =
            metcon (Intervals { rounds = 10, workSeconds = 30, restSeconds = 30 })
                (everyRound ( Set.doing AsManyAsYouCan Exercises.burpee |> Set.withNote "partner rests", [] ))
      }
    , { id = "pass-the-bell"
      , name = "Pass the bell"
      , company = WithPartner
      , warmUp = Nothing
      , mainBlocks =
            metcon (Amrap { seconds = 16 * 60 })
                (everyRound
                    ( Set.reps 30 Exercises.kettlebellSwing |> Set.withNote "shared"
                    , [ Set.reps 20 Exercises.gobletSquat |> Set.withNote "shared"
                      , Set.doing (Meters 200) Exercises.run |> Set.withNote "together"
                      ]
                    )
                )
      }
    , { id = "heavy-fives"
      , name = "Heavy fives"
      , company = Solo
      , warmUp =
            Just
                { format = Amrap { seconds = 5 * 60 }
                , rounds =
                    everyRound
                        ( Set.reps 20 Exercises.jumpingJack
                        , [ Set.reps 10 Exercises.airSquat
                          , Set.reps 5 Exercises.pushUp
                          ]
                        )
                }
      , mainBlocks =
            ( { skillBlocks = [ { format = Emom { rounds = 4, everySeconds = 60 }, rounds = everyRound ( Set.reps 10 Exercises.hipHinge, [] ) } ]
              , kind = Strength
              , prescription = { format = Emom { rounds = 5, everySeconds = 2 * 60 }, rounds = everyRound ( Set.reps 5 Exercises.deadlift |> Set.lifting Heavy, [] ) }
              }
            , [ { skillBlocks = []
                , kind = Metcon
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
                }
              ]
            )
      }
    , { id = "bar-and-rope"
      , name = "Bar and rope"
      , company = Solo
      , warmUp =
            Just
                { format = Amrap { seconds = 4 * 60 }
                , rounds =
                    everyRound
                        ( Set.reps 10 Exercises.airSquat
                        , [ Set.reps 10 Exercises.mountainClimber
                          , Set.reps 5 Exercises.pushUp
                          ]
                        )
                }
      , mainBlocks =
            ( { skillBlocks = [ { format = Emom { rounds = 3, everySeconds = 60 }, rounds = everyRound ( Set.reps 8 Exercises.scapPullUp, [] ) } ]
              , kind = Strength
              , prescription = { format = RoundsWithRest { rounds = 4, restSeconds = 90, capSeconds = 8 * 60 }, rounds = everyRound ( Set.reps 5 Exercises.pullUp |> Set.withNote "slow", [] ) }
              }
            , [ { skillBlocks = [ { format = Emom { rounds = 3, everySeconds = 60 }, rounds = everyRound ( Set.reps 40 Exercises.singleUnder, [] ) } ]
                , kind = Metcon
                , prescription =
                    { format = ForTime { rounds = 4, capSeconds = 10 * 60 }
                    , rounds =
                        everyRound
                            ( Set.reps 30 Exercises.doubleUnder
                            , [ Set.reps 15 Exercises.airSquat
                              , Set.reps 10 Exercises.pushUp
                              ]
                            )
                    }
                }
              ]
            )
      }
    ]


metcon : Format -> NonEmpty Round -> NonEmpty MainBlock
metcon format rounds =
    ( { skillBlocks = [], kind = Metcon, prescription = { format = format, rounds = rounds } }, [] )


everyRound : Round -> NonEmpty Round
everyRound round =
    ( round, [] )


find : String -> Maybe Workout
find id =
    all |> List.filter (\workout -> workout.id == id) |> List.head
