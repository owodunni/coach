module Exercises.Library exposing (airSquat, all, boxJump, burpee, cleanAndJerk, deadlift, devilsPress, doubleUnder, dumbbellSnatch, gobletSquat, hipHinge, jumpingJack, kettlebellSwing, lunge, mountainClimber, plank, pullUp, pushUp, run, scapPullUp, singleUnder, sitUp, thruster, toesToBar)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise, Skill(..), Substitute(..))
import Exercises.Muscle exposing (Muscle(..))
import Exercises.Video as Video
import Exercises.Zones as Zones exposing (Zone(..))
import Id


all : List Exercise
all =
    [ airSquat
    , pushUp
    , burpee
    , sitUp
    , lunge
    , mountainClimber
    , plank
    , jumpingJack
    , run
    , pullUp
    , toesToBar
    , doubleUnder
    , boxJump
    , kettlebellSwing
    , gobletSquat
    , dumbbellSnatch
    , devilsPress
    , deadlift
    , thruster
    , cleanAndJerk
    , hipHinge
    , scapPullUp
    , hangingKneeRaise
    , singleUnder
    , boxStepUp
    ]


airSquat : Exercise
airSquat =
    { id = Id.fromString "air-squat"
    , name = "Air squats"
    , equipment = []
    , summary = "Sit down between your hips and stand up tall."
    , steps =
        [ "Stand with your feet shoulder-width apart, toes slightly out."
        , "Send your hips back and down, keeping your heels on the floor and your chest up."
        , "Go below parallel, then stand until your hips are fully open."
        ]
    , skills = []
    , scalings = [ "to a bench or plyo box" ]
    , substitutes = []
    , video = Video.fromId "rMvwVtlqjTE"
    , sources = []
    , zones = Just (Zones.from { main = [ Thighs ], lesser = [] })
    }


pushUp : Exercise
pushUp =
    { id = Id.fromString "push-up"
    , name = "Push-ups"
    , equipment = []
    , summary = "Chest to the floor and back up in one straight line."
    , steps =
        [ "Start in a plank with your hands just outside your shoulders."
        , "Lower until your chest touches the floor, elbows close to your body."
        , "Press up without letting your hips sag."
        ]
    , skills = []
    , scalings = [ "on your knees" ]
    , substitutes = []
    , video = Video.fromId "0pkjOk0EiAk"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Chest, Triceps ], lesser = [ Abs ] })
    }


burpee : Exercise
burpee =
    { id = Id.fromString "burpee"
    , name = "Burpees"
    , equipment = []
    , summary = "Down to the floor, back up, and jump."
    , steps =
        [ "Drop your hands to the floor and jump or step your feet back."
        , "Lower your chest and thighs to the floor."
        , "Jump or step your feet in, then jump and clap overhead."
        ]
    , skills = []
    , scalings = [ "stepping, without the jump" ]
    , substitutes = []
    , video = Video.fromId "auBLPXO8Fww"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Quads, Chest ], lesser = [ Glutes, Hamstrings, Shoulders, Triceps, Abs ] })
    }


sitUp : Exercise
sitUp =
    { id = Id.fromString "sit-up"
    , name = "Sit-ups"
    , equipment = []
    , summary = "From flat on your back to sitting tall."
    , steps =
        [ "Lie on your back with the soles of your feet together."
        , "Touch the floor behind your head."
        , "Sit up until your shoulders are over your hips and touch your toes."
        ]
    , skills = []
    , scalings = [ "with your feet anchored" ]
    , substitutes = []
    , video = Video.fromId "VIZX2Ru9qU8"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Abs, Obliques ], lesser = [] })
    }


lunge : Exercise
lunge =
    { id = Id.fromString "lunge"
    , name = "Walking lunges"
    , equipment = []
    , summary = "Long steps, with the back knee touching the floor."
    , steps =
        [ "Step forward and lower until your back knee gently touches the floor."
        , "Keep your front heel down and your chest up."
        , "Stand up fully before the next step."
        ]
    , skills = []
    , scalings = [ "without touching the floor with your knee" ]
    , substitutes = []
    , video = Video.fromId "DlhojghkaQ0"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Quads ], lesser = [ Glutes ] })
    }


mountainClimber : Exercise
mountainClimber =
    { id = Id.fromString "mountain-climber"
    , name = "Mountain climbers"
    , equipment = []
    , summary = "Run in place in a plank."
    , steps =
        [ "Start in a plank with your shoulders over your hands."
        , "Drive one knee towards your chest, then switch."
        , "Keep your hips level and move quickly."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    , video = Nothing
    , sources = []
    , zones = Just (Zones.from { main = [ Core ], lesser = [ Push ] })
    }


plank : Exercise
plank =
    { id = Id.fromString "plank"
    , name = "Plank"
    , equipment = []
    , summary = "Hold one straight line from head to heels."
    , steps =
        [ "Rest on your forearms and toes, elbows under your shoulders."
        , "Squeeze your glutes and brace your stomach."
        , "Breathe, and stop when your hips start to sag."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    , video = Nothing
    , sources = []
    , zones = Just (Zones.from { main = [ Core ], lesser = [] })
    }


jumpingJack : Exercise
jumpingJack =
    { id = Id.fromString "jumping-jack"
    , name = "Jumping jacks"
    , equipment = []
    , summary = "Jump your feet out and your hands overhead."
    , steps =
        [ "Stand tall with your arms at your sides."
        , "Jump your feet apart while your hands meet overhead."
        , "Jump back and repeat at a steady pace."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    , video = Nothing
    , sources = []
    , zones = Just (Zones.from { main = [ LowerLegs ], lesser = [] })
    }


run : Exercise
run =
    { id = Id.fromString "run"
    , name = "Run"
    , equipment = []
    , summary = "Move forward at a steady stride, landing light on your feet."
    , steps =
        [ "Lean forward slightly from the ankles."
        , "Take short, quick steps that land under your hips."
        , "Keep your shoulders relaxed and swing your arms forward and back."
        ]
    , skills = []
    , scalings = [ "running in place for the same time" ]
    , substitutes = []
    , video = Nothing
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Calves ], lesser = [ Quads, Glutes, Hamstrings, Shins ] })
    }


pullUp : Exercise
pullUp =
    { id = Id.fromString "pull-up"
    , name = "Pull-ups"
    , equipment = [ Equipment.pullUpBar ]
    , summary = "From a dead hang to your chin over the bar."
    , steps =
        [ "Hang with your hands just outside your shoulders and your arms straight."
        , "Pull your elbows down until your chin is over the bar."
        , "Lower with control."
        ]
    , skills = [ Skill scapPullUp ]
    , scalings = [ "with a band to stand in", "jumping up and lowering slowly" ]
    , substitutes = []
    , video = Video.fromId "HRV5YKKaeVw"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ UpperBack, Biceps ], lesser = [] })
    }


toesToBar : Exercise
toesToBar =
    { id = Id.fromString "toes-to-bar"
    , name = "Toes-to-bar"
    , equipment = [ Equipment.pullUpBar ]
    , summary = "Hang from the bar and bring your toes up to it."
    , steps =
        [ "Hang with active shoulders."
        , "Pull your toes up until both touch the bar."
        , "Lower your legs with control, back into the swing if you are kipping."
        ]
    , skills = [ Skill hangingKneeRaise ]
    , scalings = [ "only knees to chest" ]
    , substitutes = [ Substitute 1 sitUp.id ]
    , video = Video.fromId "xX9Hzi7Onnw"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Abs, Obliques ], lesser = [ Forearms ] })
    }


doubleUnder : Exercise
doubleUnder =
    { id = Id.fromString "double-under"
    , name = "Double-unders"
    , equipment = [ Equipment.jumpRope ]
    , summary = "The rope passes twice under each jump."
    , steps =
        [ "Keep your elbows in and turn the rope with your wrists."
        , "Jump a little higher than usual with straight legs."
        , "Land softly on the balls of your feet."
        ]
    , skills = [ Skill singleUnder ]
    , scalings = []
    , substitutes = [ Substitute 2 singleUnder.id, Substitute 1 jumpingJack.id ]
    , video = Video.fromId "82jNjDS19lg"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Calves ], lesser = [] })
    }


boxJump : Exercise
boxJump =
    { id = Id.fromString "box-jump"
    , name = "Box jumps"
    , equipment = [ Equipment.plyoBox ]
    , summary = "Jump onto the plyo box and stand up."
    , steps =
        [ "Stand a short step from the plyo box and swing your arms."
        , "Land softly with both feet fully on the plyo box."
        , "Stand tall, then step down."
        ]
    , skills = []
    , scalings = [ "onto a lower plyo box" ]
    , substitutes = [ Substitute 1 boxStepUp.id ]
    , video = Video.fromId "NBY9-kTuHEk"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Quads ], lesser = [ Glutes, Calves ] })
    }


kettlebellSwing : Exercise
kettlebellSwing =
    { id = Id.fromString "kettlebell-swing"
    , name = "Kettlebell swings"
    , equipment = [ Equipment.kettlebell ]
    , summary = "A powerful hip snap that floats the bell."
    , steps =
        [ "Hinge at the hips and hike the bell back between your legs."
        , "Snap your hips open and let the bell float up."
        , "Keep your back flat and your arms relaxed."
        ]
    , skills = [ Skill hipHinge ]
    , scalings = [ "only to chest height" ]
    , substitutes = []
    , video = Nothing
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Glutes, Hamstrings ], lesser = [ Forearms, Abs, Obliques ] })
    }


gobletSquat : Exercise
gobletSquat =
    { id = Id.fromString "goblet-squat"
    , name = "Goblet squats"
    , equipment = [ Equipment.kettlebell ]
    , summary = "A squat with the bell held at your chest."
    , steps =
        [ "Hold the kettlebell close to your chest."
        , "Squat below parallel with your elbows inside your knees."
        , "Stand up without letting your chest drop."
        ]
    , skills = [ Skill airSquat ]
    , scalings = []
    , substitutes = [ Substitute 1 airSquat.id ]
    , video = Nothing
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Quads ], lesser = [ Glutes, Abs, Obliques ] })
    }


dumbbellSnatch : Exercise
dumbbellSnatch =
    { id = Id.fromString "dumbbell-snatch"
    , name = "Dumbbell snatches"
    , equipment = [ Equipment.dumbbells ]
    , summary = "One dumbbell from the floor to overhead in one move."
    , steps =
        [ "Start with the dumbbell between your feet and your back flat."
        , "Jump and pull it close to your body."
        , "Catch it overhead with a straight arm. Switch arms every repetition."
        ]
    , skills = [ Skill hipHinge ]
    , scalings = []
    , substitutes = [ Substitute 1 kettlebellSwing.id ]
    , video = Nothing
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Glutes, Shoulders ], lesser = [ Quads, Forearms, Abs, Obliques ] })
    }


devilsPress : Exercise
devilsPress =
    { id = Id.fromString "devils-press"
    , name = "Devil's presses"
    , equipment = [ Equipment.dumbbells ]
    , summary = "A burpee over dumbbells, then swing them overhead."
    , steps =
        [ "Do a burpee with your hands on the dumbbells."
        , "Swing the dumbbells back between your legs."
        , "Snap your hips and bring them overhead in one move."
        ]
    , skills = [ Skill burpee, Skill hipHinge ]
    , scalings = []
    , substitutes = [ Substitute 1 burpee.id ]
    , video = Nothing
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Quads, Glutes, Shoulders ], lesser = [ Abs, Obliques ] })
    }


deadlift : Exercise
deadlift =
    { id = Id.fromString "deadlift"
    , name = "Deadlifts"
    , equipment = [ Equipment.barbell ]
    , summary = "Pick the bar up from the floor and stand tall."
    , steps =
        [ "Stand with the bar over the middle of your feet."
        , "Grip the bar, lift your chest and brace."
        , "Push the floor away and keep the bar against your legs."
        ]
    , skills = [ Skill hipHinge ]
    , scalings = []
    , substitutes = []
    , video = Video.fromId "1ZXobu7JvvE"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Glutes, Hamstrings ], lesser = [ LowerBack, UpperBack ] })
    }


thruster : Exercise
thruster =
    { id = Id.fromString "thruster"
    , name = "Thrusters"
    , equipment = [ Equipment.barbell ]
    , summary = "A front squat straight into an overhead press."
    , steps =
        [ "Rest the bar on your shoulders with your elbows high."
        , "Squat below parallel."
        , "Drive up hard and use the speed to press the bar overhead."
        ]
    , skills = [ Skill airSquat ]
    , scalings = []
    , substitutes = []
    , video = Video.fromId "L219ltL15zk"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Quads, Shoulders ], lesser = [ Glutes, Abs, Obliques ] })
    }


cleanAndJerk : Exercise
cleanAndJerk =
    { id = Id.fromString "clean-and-jerk"
    , name = "Clean and jerks"
    , equipment = [ Equipment.barbell ]
    , summary = "From the floor to your shoulders to overhead."
    , steps =
        [ "Lift the bar from the floor and jump it up to your shoulders."
        , "Dip and drive the bar overhead."
        , "Stand with your arms straight before you lower it."
        ]
    , skills = [ Skill hipHinge ]
    , scalings = []
    , substitutes = [ Substitute 1 dumbbellSnatch.id ]
    , video = Video.fromId "PjY1rH4_MOA"
    , sources = []
    , zones = Just (Zones.from { main = [ Hips, Push ], lesser = [ Thighs, Pull ] })
    }


hipHinge : Exercise
hipHinge =
    { id = Id.fromString "hip-hinge"
    , name = "Hip hinges"
    , equipment = []
    , summary = "Fold at the hips with a flat back."
    , steps =
        [ "Stand tall with your hands on your hips and your knees soft."
        , "Push your hips straight back until you feel the back of your legs, keeping your back flat."
        , "Squeeze your glutes to stand up again."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    , video = Nothing
    , sources = []
    , zones = Just (Zones.from { main = [ Hips ], lesser = [] })
    }


scapPullUp : Exercise
scapPullUp =
    { id = Id.fromString "scap-pull-up"
    , name = "Scap pull-ups"
    , equipment = [ Equipment.pullUpBar ]
    , summary = "The first bit of a pull-up, with straight arms."
    , steps =
        [ "Hang from the bar with your arms straight."
        , "Pull your shoulders down, away from your ears, without bending your arms."
        , "Hold for a moment, then sink back into the hang."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    , video = Nothing
    , sources = []
    , zones = Just (Zones.from { main = [ Pull ], lesser = [] })
    }


hangingKneeRaise : Exercise
hangingKneeRaise =
    { id = Id.fromString "hanging-knee-raise"
    , name = "Hanging knee raises"
    , equipment = [ Equipment.pullUpBar ]
    , summary = "Hang from the bar and lift your knees to your chest."
    , steps =
        [ "Hang with active shoulders and your legs together."
        , "Lift your knees above your hips."
        , "Lower them slowly, without swinging."
        ]
    , skills = []
    , scalings = []
    , substitutes = [ Substitute 1 sitUp.id ]
    , video = Nothing
    , sources = []
    , zones = Just (Zones.from { main = [ Core ], lesser = [ Pull ] })
    }


singleUnder : Exercise
singleUnder =
    { id = Id.fromString "single-under"
    , name = "Single-unders"
    , equipment = [ Equipment.jumpRope ]
    , summary = "The rope passes once under each jump."
    , steps =
        [ "Keep your elbows in and your hands at your hips."
        , "Turn the rope with your wrists, not your arms."
        , "Jump just high enough for the rope to pass."
        ]
    , skills = []
    , scalings = []
    , substitutes = [ Substitute 1 jumpingJack.id ]
    , video = Video.fromId "hCuXYrTOMxI"
    , sources = []
    , zones = Just (Zones.fromMuscles { main = [ Calves ], lesser = [] })
    }


boxStepUp : Exercise
boxStepUp =
    { id = Id.fromString "box-step-up"
    , name = "Box step-ups"
    , equipment = [ Equipment.plyoBox ]
    , summary = "Step onto the plyo box, one foot at a time."
    , steps =
        [ "Put your whole foot on the plyo box."
        , "Push through that foot and stand tall with both feet on the plyo box."
        , "Step down with control. Switch legs every repetition."
        ]
    , skills = []
    , scalings = []
    , substitutes = [ Substitute 1 lunge.id ]
    , video = Video.fromId "5qjqDHOUh-A"
    , sources = []
    , zones = Just (Zones.from { main = [ Thighs ], lesser = [] })
    }
