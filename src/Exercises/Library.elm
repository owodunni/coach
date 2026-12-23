module Exercises.Library exposing (airSquat, all, boxJump, burpee, cleanAndJerk, deadlift, devilsPress, doubleUnder, dumbbellSnatch, find, gobletSquat, hipHinge, jumpingJack, kettlebellSwing, lunge, mountainClimber, plank, pullUp, pushUp, run, scapPullUp, singleUnder, sitUp, thruster, toesToBar)

import Exercises.Equipment exposing (Equipment(..))
import Exercises.Exercise exposing (Exercise, Skill(..), Substitute(..))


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
    ]


find : String -> Maybe Exercise
find id =
    all |> List.filter (\exercise -> exercise.id == id) |> List.head


airSquat : Exercise
airSquat =
    { id = "air-squat"
    , name = "Air squats"
    , equipment = []
    , summary = "Sit down between your hips and stand up tall."
    , steps =
        [ "Stand with your feet shoulder-width apart, toes slightly out."
        , "Send your hips back and down, keeping your heels on the floor and your chest up."
        , "Go below parallel, then stand until your hips are fully open."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


pushUp : Exercise
pushUp =
    { id = "push-up"
    , name = "Push-ups"
    , equipment = []
    , summary = "Chest to the floor and back up in one straight line."
    , steps =
        [ "Start in a plank with your hands just outside your shoulders."
        , "Lower until your chest touches the floor, elbows close to your body."
        , "Press up without letting your hips sag."
        ]
    , skills = []
    , scalings = [ "Drop to your knees." ]
    , substitutes = []
    }


burpee : Exercise
burpee =
    { id = "burpee"
    , name = "Burpees"
    , equipment = []
    , summary = "Down to the floor, back up, and jump."
    , steps =
        [ "Drop your hands to the floor and jump or step your feet back."
        , "Lower your chest and thighs to the floor."
        , "Jump or step your feet in, then jump and clap overhead."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


sitUp : Exercise
sitUp =
    { id = "sit-up"
    , name = "Sit-ups"
    , equipment = []
    , summary = "From flat on your back to sitting tall."
    , steps =
        [ "Lie on your back with the soles of your feet together."
        , "Touch the floor behind your head."
        , "Sit up until your shoulders are over your hips and touch your toes."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


lunge : Exercise
lunge =
    { id = "lunge"
    , name = "Walking lunges"
    , equipment = []
    , summary = "Long steps, with the back knee touching the floor."
    , steps =
        [ "Step forward and lower until your back knee gently touches the floor."
        , "Keep your front heel down and your chest up."
        , "Stand up fully before the next step."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


mountainClimber : Exercise
mountainClimber =
    { id = "mountain-climber"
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
    }


plank : Exercise
plank =
    { id = "plank"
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
    }


jumpingJack : Exercise
jumpingJack =
    { id = "jumping-jack"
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
    }


run : Exercise
run =
    { id = "run"
    , name = "Run"
    , equipment = []
    , summary = "An easy start, and a pace you can come back from."
    , steps =
        [ "Lean forward slightly from the ankles."
        , "Take short, quick steps that land under your hips."
        , "No room to run? Run in place for the same time."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


pullUp : Exercise
pullUp =
    { id = "pull-up"
    , name = "Pull-ups"
    , equipment = [ PullUpBar ]
    , summary = "From a dead hang to your chin over the bar."
    , steps =
        [ "Hang with your hands just outside your shoulders and your arms straight."
        , "Pull your elbows down until your chin is over the bar."
        , "Lower with control."
        ]
    , skills = [ Skill scapPullUp ]
    , scalings = [ "Loop a band over the bar and stand in it.", "Jump up and lower yourself slowly." ]
    , substitutes = []
    }


toesToBar : Exercise
toesToBar =
    { id = "toes-to-bar"
    , name = "Toes-to-bar"
    , equipment = [ PullUpBar ]
    , summary = "Hang from the bar and bring your toes up to it."
    , steps =
        [ "Hang with active shoulders."
        , "Pull your toes up until both touch the bar."
        , "Lower your legs with control, without swinging."
        ]
    , skills = [ Skill hangingKneeRaise ]
    , scalings = [ "Bring your knees to your chest instead." ]
    , substitutes = [ Substitute sitUp ]
    }


doubleUnder : Exercise
doubleUnder =
    { id = "double-under"
    , name = "Double-unders"
    , equipment = [ JumpRope ]
    , summary = "The rope passes twice under each jump."
    , steps =
        [ "Keep your elbows in and turn the rope with your wrists."
        , "Jump a little higher than usual with straight legs."
        , "Land softly on the balls of your feet."
        ]
    , skills = [ Skill singleUnder ]
    , scalings = [ "Do twice as many single-unders." ]
    , substitutes = [ Substitute jumpingJack ]
    }


boxJump : Exercise
boxJump =
    { id = "box-jump"
    , name = "Box jumps"
    , equipment = [ Box ]
    , summary = "Jump onto the box and stand up."
    , steps =
        [ "Stand a short step from the box and swing your arms."
        , "Land softly with both feet fully on the box."
        , "Stand tall, then step down."
        ]
    , skills = []
    , scalings = [ "Step up instead of jumping." ]
    , substitutes = []
    }


kettlebellSwing : Exercise
kettlebellSwing =
    { id = "kettlebell-swing"
    , name = "Kettlebell swings"
    , equipment = [ Kettlebell ]
    , summary = "A powerful hip snap that floats the bell."
    , steps =
        [ "Hinge at the hips and hike the bell back between your legs."
        , "Snap your hips open and let the bell float up."
        , "Keep your back flat and your arms relaxed."
        ]
    , skills = [ Skill hipHinge ]
    , scalings = []
    , substitutes = []
    }


gobletSquat : Exercise
gobletSquat =
    { id = "goblet-squat"
    , name = "Goblet squats"
    , equipment = [ Kettlebell ]
    , summary = "A squat with the bell held at your chest."
    , steps =
        [ "Hold the kettlebell close to your chest."
        , "Squat below parallel with your elbows inside your knees."
        , "Stand up without letting your chest drop."
        ]
    , skills = []
    , scalings = []
    , substitutes = [ Substitute airSquat ]
    }


dumbbellSnatch : Exercise
dumbbellSnatch =
    { id = "dumbbell-snatch"
    , name = "Dumbbell snatches"
    , equipment = [ Dumbbells ]
    , summary = "One dumbbell from the floor to overhead in one move."
    , steps =
        [ "Start with the dumbbell between your feet and your back flat."
        , "Jump and pull it close to your body."
        , "Catch it overhead with a straight arm. Switch arms every rep."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


devilsPress : Exercise
devilsPress =
    { id = "devils-press"
    , name = "Devil's presses"
    , equipment = [ Dumbbells ]
    , summary = "A burpee over dumbbells, then swing them overhead."
    , steps =
        [ "Do a burpee with your hands on the dumbbells."
        , "Swing the dumbbells back between your legs."
        , "Snap your hips and bring them overhead in one move."
        ]
    , skills = []
    , scalings = []
    , substitutes = [ Substitute burpee ]
    }


deadlift : Exercise
deadlift =
    { id = "deadlift"
    , name = "Deadlifts"
    , equipment = [ Barbell ]
    , summary = "Pick the bar up from the floor and stand tall."
    , steps =
        [ "Stand with the bar over the middle of your feet."
        , "Grip the bar, lift your chest and brace."
        , "Push the floor away and keep the bar against your legs."
        ]
    , skills = [ Skill hipHinge ]
    , scalings = []
    , substitutes = []
    }


thruster : Exercise
thruster =
    { id = "thruster"
    , name = "Thrusters"
    , equipment = [ Barbell ]
    , summary = "A front squat straight into an overhead press."
    , steps =
        [ "Rest the bar on your shoulders with your elbows high."
        , "Squat below parallel."
        , "Drive up hard and use the speed to press the bar overhead."
        ]
    , skills = [ Skill airSquat ]
    , scalings = []
    , substitutes = []
    }


cleanAndJerk : Exercise
cleanAndJerk =
    { id = "clean-and-jerk"
    , name = "Clean and jerks"
    , equipment = [ Barbell ]
    , summary = "From the floor to your shoulders to overhead."
    , steps =
        [ "Lift the bar from the floor and jump it up to your shoulders."
        , "Dip and drive the bar overhead."
        , "Stand with your arms straight before you lower it."
        ]
    , skills = [ Skill hipHinge ]
    , scalings = []
    , substitutes = [ Substitute dumbbellSnatch ]
    }


hipHinge : Exercise
hipHinge =
    { id = "hip-hinge"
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
    }


scapPullUp : Exercise
scapPullUp =
    { id = "scap-pull-up"
    , name = "Scap pull-ups"
    , equipment = [ PullUpBar ]
    , summary = "The first bit of a pull-up, with straight arms."
    , steps =
        [ "Hang from the bar with your arms straight."
        , "Pull your shoulders down, away from your ears, without bending your arms."
        , "Hold for a moment, then sink back into the hang."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


hangingKneeRaise : Exercise
hangingKneeRaise =
    { id = "hanging-knee-raise"
    , name = "Hanging knee raises"
    , equipment = [ PullUpBar ]
    , summary = "Hang from the bar and lift your knees to your chest."
    , steps =
        [ "Hang with active shoulders and your legs together."
        , "Lift your knees above your hips."
        , "Lower them slowly, without swinging."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }


singleUnder : Exercise
singleUnder =
    { id = "single-under"
    , name = "Single-unders"
    , equipment = [ JumpRope ]
    , summary = "The rope passes once under each jump."
    , steps =
        [ "Keep your elbows in and your hands at your hips."
        , "Turn the rope with your wrists, not your arms."
        , "Jump just high enough for the rope to pass."
        ]
    , skills = []
    , scalings = []
    , substitutes = []
    }
