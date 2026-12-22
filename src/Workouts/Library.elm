module Workouts.Library exposing (all, find)

import Exercises.Library as Exercises
import Timer.Format as Format exposing (Format(..))
import Workouts.Workout exposing (Company(..), Workout)


all : List Workout
all =
    [ { id = "cindy"
      , name = "Cindy"
      , company = Solo
      , format = Amrap { seconds = 20 * 60 }
      , movements =
            [ { dose = "5", exercise = Exercises.pullUp }
            , { dose = "10", exercise = Exercises.pushUp }
            , { dose = "15", exercise = Exercises.airSquat }
            ]
      }
    , { id = "living-room"
      , name = "Living room"
      , company = Solo
      , format = Amrap { seconds = 12 * 60 }
      , movements =
            [ { dose = "8", exercise = Exercises.burpee }
            , { dose = "12", exercise = Exercises.pushUp }
            , { dose = "16", exercise = Exercises.airSquat }
            , { dose = "20", exercise = Exercises.sitUp }
            ]
      }
    , { id = "fran"
      , name = "Fran"
      , company = Solo
      , format = ForTime { rounds = 3, capSeconds = 10 * 60 }
      , movements =
            [ { dose = "21-15-9 at 43/30 kg", exercise = Exercises.thruster }
            , { dose = "21-15-9", exercise = Exercises.pullUp }
            ]
      }
    , { id = "squat-tabata"
      , name = "Squat Tabata"
      , company = Solo
      , format = Format.tabata
      , movements =
            [ { dose = "Max", exercise = Exercises.airSquat }
            ]
      }
    , { id = "helen"
      , name = "Helen"
      , company = Solo
      , format = ForTime { rounds = 3, capSeconds = 15 * 60 }
      , movements =
            [ { dose = "400 m", exercise = Exercises.run }
            , { dose = "21 at 24/16 kg", exercise = Exercises.kettlebellSwing }
            , { dose = "12", exercise = Exercises.pullUp }
            ]
      }
    , { id = "out-and-back"
      , name = "Out and back"
      , company = Solo
      , format = ForTime { rounds = 5, capSeconds = 25 * 60 }
      , movements =
            [ { dose = "400 m", exercise = Exercises.run }
            , { dose = "15", exercise = Exercises.airSquat }
            , { dose = "10", exercise = Exercises.pushUp }
            ]
      }
    , { id = "annie"
      , name = "Annie"
      , company = Solo
      , format = ForTime { rounds = 5, capSeconds = 12 * 60 }
      , movements =
            [ { dose = "50-40-30-20-10", exercise = Exercises.doubleUnder }
            , { dose = "50-40-30-20-10", exercise = Exercises.sitUp }
            ]
      }
    , { id = "on-the-minute"
      , name = "On the minute"
      , company = Solo
      , format = Emom { rounds = 10 }
      , movements =
            [ { dose = "6", exercise = Exercises.burpee }
            , { dose = "10", exercise = Exercises.airSquat }
            ]
      }
    , { id = "angie"
      , name = "Angie"
      , company = Solo
      , format = ForTime { rounds = 1, capSeconds = 30 * 60 }
      , movements =
            [ { dose = "100", exercise = Exercises.pullUp }
            , { dose = "100", exercise = Exercises.pushUp }
            , { dose = "100", exercise = Exercises.sitUp }
            , { dose = "100", exercise = Exercises.airSquat }
            ]
      }
    , { id = "bell-ringer"
      , name = "Bell ringer"
      , company = Solo
      , format = Amrap { seconds = 15 * 60 }
      , movements =
            [ { dose = "15", exercise = Exercises.kettlebellSwing }
            , { dose = "10", exercise = Exercises.gobletSquat }
            , { dose = "5", exercise = Exercises.burpee }
            ]
      }
    , { id = "chelsea"
      , name = "Chelsea"
      , company = Solo
      , format = Emom { rounds = 30 }
      , movements =
            [ { dose = "5", exercise = Exercises.pullUp }
            , { dose = "10", exercise = Exercises.pushUp }
            , { dose = "15", exercise = Exercises.airSquat }
            ]
      }
    , { id = "core-forty"
      , name = "Core forty"
      , company = Solo
      , format = Intervals { rounds = 10, workSeconds = 40, restSeconds = 20 }
      , movements =
            [ { dose = "Alternate", exercise = Exercises.plank }
            , { dose = "Alternate", exercise = Exercises.mountainClimber }
            ]
      }
    , { id = "grace"
      , name = "Grace"
      , company = Solo
      , format = ForTime { rounds = 1, capSeconds = 8 * 60 }
      , movements =
            [ { dose = "30 at 61/43 kg", exercise = Exercises.cleanAndJerk }
            ]
      }
    , { id = "box-office"
      , name = "Box office"
      , company = Solo
      , format = Amrap { seconds = 10 * 60 }
      , movements =
            [ { dose = "10", exercise = Exercises.boxJump }
            , { dose = "10", exercise = Exercises.pushUp }
            , { dose = "10", exercise = Exercises.sitUp }
            ]
      }
    , { id = "dumbbell-devil"
      , name = "Dumbbell devil"
      , company = Solo
      , format = ForTime { rounds = 4, capSeconds = 16 * 60 }
      , movements =
            [ { dose = "20", exercise = Exercises.dumbbellSnatch }
            , { dose = "10", exercise = Exercises.devilsPress }
            , { dose = "20", exercise = Exercises.lunge }
            ]
      }
    , { id = "heavy-air"
      , name = "Heavy air"
      , company = Solo
      , format = Emom { rounds = 12 }
      , movements =
            [ { dose = "5 at 100/70 kg", exercise = Exercises.deadlift }
            , { dose = "5", exercise = Exercises.toesToBar }
            ]
      }
    , { id = "hotel-hallway"
      , name = "Hotel hallway"
      , company = Solo
      , format = ForTime { rounds = 4, capSeconds = 10 * 60 }
      , movements =
            [ { dose = "30", exercise = Exercises.jumpingJack }
            , { dose = "20", exercise = Exercises.lunge }
            , { dose = "10", exercise = Exercises.burpee }
            ]
      }
    , { id = "you-go-i-go"
      , name = "You go, I go"
      , company = WithPartner
      , format = Amrap { seconds = 20 * 60 }
      , movements =
            [ { dose = "10, then switch", exercise = Exercises.burpee }
            , { dose = "20, then switch", exercise = Exercises.airSquat }
            , { dose = "20, then switch", exercise = Exercises.sitUp }
            ]
      }
    , { id = "hold-the-line"
      , name = "Hold the line"
      , company = WithPartner
      , format = ForTime { rounds = 3, capSeconds = 20 * 60 }
      , movements =
            [ { dose = "40 shared, partner holds a plank", exercise = Exercises.pushUp }
            , { dose = "60 shared", exercise = Exercises.airSquat }
            , { dose = "40 shared", exercise = Exercises.lunge }
            ]
      }
    , { id = "quick-pair"
      , name = "Quick pair"
      , company = WithPartner
      , format = Intervals { rounds = 10, workSeconds = 30, restSeconds = 30 }
      , movements =
            [ { dose = "Max, partner rests", exercise = Exercises.burpee }
            ]
      }
    , { id = "pass-the-bell"
      , name = "Pass the bell"
      , company = WithPartner
      , format = Amrap { seconds = 16 * 60 }
      , movements =
            [ { dose = "30 shared", exercise = Exercises.kettlebellSwing }
            , { dose = "20 shared", exercise = Exercises.gobletSquat }
            , { dose = "200 m together", exercise = Exercises.run }
            ]
      }
    ]


find : String -> Maybe Workout
find id =
    all |> List.filter (\workout -> workout.id == id) |> List.head
