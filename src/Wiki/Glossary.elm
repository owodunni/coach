module Wiki.Glossary exposing (amrap, arch, athlete, attempt, block, box, briefing, cap, change, chipper, clock, company, composedWorkout, cue, emom, equipment, exercise, favourite, filter, forTime, format, history, hollow, intervals, kind, kipping, level, library, load, mainBlock, measure, metcon, note, option, ownWorkout, pairing, phase, practice, prescription, rangeOfMotion, rating, repScheme, rest, result, round, roundsWithRest, rx, scaled, scaling, score, set, skill, skillBlock, source, split, strength, stretch, strict, substitute, target, timeline, timer, warmUp, wiki, workCapacity, workout, workoutOfTheDay)

import Clock.Timeline exposing (Cue, Phase, Timeline)
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise, Skill, Substitute)
import Exercises.Source exposing (Source)
import Timer.Format exposing (Format)
import Wiki.Word as Word exposing (Word)
import Workouts.Attempt exposing (Attempt, Change, Rating)
import Workouts.Block exposing (Block, Company, Kind, MainKind)
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Favourites exposing (Favourites)
import Workouts.Filter exposing (Filter)
import Workouts.Prescription exposing (Prescription, Round)
import Workouts.Score exposing (Measure, Score)
import Workouts.Set exposing (Load, Set, Target)
import Workouts.Workout exposing (Workout)


workout : Word Workout
workout =
    Word.define
        { title = "Workout"
        , summary = "All the training you do in one go, as one or more blocks."
        , details = [ "It can start with a warm-up, and it ends with a main block. All of it counts towards the time you have." ]
        }


block : Word Block
block =
    Word.define
        { title = "Block"
        , summary = "Some of the training in a workout, with its own prescription."
        , details = [ "Heavy deadlifts and then a short AMRAP are two blocks. Each has a name, and a kind that says what it is for. The same block can be in many workouts. It can have a video, and sources that say where it comes from." ]
        }


pairing : Word String
pairing =
    Word.define
        { title = "Pairing"
        , summary = "Two blocks that go well together."
        , details = [ "Such as practising the hinge, and then heavy deadlifts. The app suggests them when you make a workout, and follows them when it composes one." ]
        }


source : Word Source
source =
    Word.define
        { title = "Source"
        , summary = "A page on the web that an exercise, a block or a workout comes from."
        , details = [ "Open it to read more, such as why a warm-up has the exercises it has. You find the sources at the end of the page of an exercise, a block or a workout." ]
        }


kind : Word Kind
kind =
    Word.define
        { title = "Kind"
        , summary = "What a block is for."
        , details = [ "Strength and metcon are the main blocks. The warm-up and the skill blocks prepare you for them." ]
        }


warmUp : Word Kind
warmUp =
    Word.define
        { title = "Warm-up"
        , summary = "Easy work that raises your heart rate and loosens you up."
        , details = [ "A workout has at most one, and it comes first.", "A general one fits any workout. A good one works your whole body: a stretch, a squat, something for your core, a push and a pull, each through its full range of motion.", "A specific one prepares you for what comes next, such as squats. Its pairings say which blocks those are.", "Neither should tire you out, which makes a warm-up a good place for practice." ]
        }


skillBlock : Word Kind
skillBlock =
    Word.define
        { title = "Skill block"
        , summary = "Practice for an exercise in the main block that follows."
        , details = [ "For example, single-unders before a metcon with double-unders. Several skill blocks can lead up to the same exercise, some easier and some harder: pick the one that fits your level." ]
        }


mainBlock : Word Kind
mainBlock =
    Word.define
        { title = "Main block"
        , summary = "What the workout is about: strength or a metcon."
        , details = [ "Every workout has at least one." ]
        }


strength : Word MainKind
strength =
    Word.define
        { title = "Strength"
        , summary = "Few repetitions, heavy or hard, with time to recover."
        , details = [ "When the prescription has a load, your score is the heaviest you lifted." ]
        }


metcon : Word MainKind
metcon =
    Word.define
        { title = "Metcon"
        , summary = "Work that keeps your heart rate high."
        , details = [ "Short for metabolic conditioning. Often an AMRAP or for time. It builds your work capacity." ]
        }


prescription : Word Prescription
prescription =
    Word.define
        { title = "Prescription"
        , summary = "What a block asks for, as a box writes it on the board."
        , details = [ "It is the same for everyone. Do exactly this, and the block is Rx." ]
        }


round : Word Round
round =
    Word.define
        { title = "Round"
        , summary = "One pass through a list of sets, and the rest after it."
        , details = [ "The next round can be the same, have other exercises, or follow a rep scheme such as 21-15-9. A chipper has only one." ]
        }


set : Word Set
set =
    Word.define
        { title = "Set"
        , summary = "One go at one exercise, with a target."
        , details = [ "Five deadlifts are one set. Add five thrusters, and you have two. A note can say how to do them. When the exercise is up to you, the set has options." ]
        }


option : Word Exercise
option =
    Word.define
        { title = "Option"
        , summary = "One of the exercises that a set lets you pick from."
        , details = [ "“200 m rowing or ski” has two. Whichever you pick, it is Rx. Pick one in the briefing, or decide when you get there. An exercise that the set does not offer is a substitute." ]
        }


target : Word Target
target =
    Word.define
        { title = "Target"
        , summary = "How much to do in a set."
        , details = [ "Repetitions, a distance, calories, a time, or as many as you can. A distance or calories can differ for men and women: 15/12 cal means 15 for men and 12 for women." ]
        }


load : Word Load
load =
    Word.define
        { title = "Load"
        , summary = "The weight in a set."
        , details = [ "43/30 kg means 43 for men and 30 for women. “Heavy” leaves the weight to you." ]
        }


note : Word String
note =
    Word.define
        { title = "Note"
        , summary = "An extra instruction for a set."
        , details = [ "For example, “slow” or “shared”. A scaling that you choose becomes a note too." ]
        }


repScheme : Word Never
repScheme =
    Word.define
        { title = "Rep scheme"
        , summary = "How many repetitions to do in each round."
        , details = [ "21-15-9 means 21 of each exercise, then 15, then 9." ]
        }


chipper : Word Never
chipper =
    Word.define
        { title = "Chipper"
        , summary = "A long list of sets that you go through once."
        , details = [ "It is one round, usually for time. You chip away at it until it is done." ]
        }


company : Word Company
company =
    Word.define
        { title = "Company"
        , summary = "Who you train with: nobody, or a partner."
        , details = [ "Partners share the work of a block. One such block, and the workout needs a partner." ]
        }


exercise : Word Exercise
exercise =
    Word.define
        { title = "Exercise"
        , summary = "Something you can learn to do, such as a thruster."
        , details = [ "Its page shows how to do it, with a video if there is one, the skills that prepare for it, its scalings, substitutes and sources, and the workouts with it." ]
        }


equipment : Word Equipment
equipment =
    Word.define
        { title = "Equipment"
        , summary = "What an exercise needs, such as a barbell."
        , details = [ "A workout needs the equipment of all its blocks. Where a set has options, you need the equipment of only one. Say what you have in the filter, which lists it in groups such as free weights, and star your favourites." ]
        }


favourite : Word Favourites
favourite =
    Word.define
        { title = "Favourite"
        , summary = "Equipment that you like to use."
        , details = [ "Star it in the filter, and it counts as equipment you have. A workout of the day that needs it comes up twice as often, when there are enough others to go between, and a composed workout with it comes first. The star stays when you do not have the equipment with you." ]
        }


skill : Word Skill
skill =
    Word.define
        { title = "Skill"
        , summary = "A smaller exercise that prepares you for a bigger one."
        , details = [ "Single-unders are a skill for double-unders. You practise them in a skill block.", "Often it is one part of the bigger one. Kipping pull-ups have two: the swing, and the strict pull-up. Practise both, and then put them together." ]
        }


scaling : Word String
scaling =
    Word.define
        { title = "Scaling"
        , summary = "An easier way to do an exercise."
        , details = [ "Push-ups on your knees, or a lighter load. It fits your level, and is still the same exercise. To do another one, choose a substitute." ]
        }


substitute : Word Substitute
substitute =
    Word.define
        { title = "Substitute"
        , summary = "Another exercise that can take the place of this one."
        , details = [ "It does a similar job. Choose it when you lack the equipment, when the exercise is too hard, or to do something else for once.", "You may have to do more or less of it. “Single-unders (2×)” means two for each double-under, so 30 become 60. A time stays the same." ]
        }


level : Word Never
level =
    Word.define
        { title = "Level"
        , summary = "How far you have come with an exercise."
        , details = [ "You judge it yourself, and choose your scalings, your substitutes and your skill blocks to match." ]
        }


strict : Word Never
strict =
    Word.define
        { title = "Strict"
        , summary = "With strength alone, without a swing or a push from your legs."
        , details = [ "A prescription that says strict means it: with kipping, you have not done it Rx. Get strong this way first, because a swing puts much more than your own weight on your shoulders." ]
        }


kipping : Word Never
kipping =
    Word.define
        { title = "Kipping"
        , summary = "Using a swing of your whole body to help you up."
        , details = [ "You swing between the arch and the hollow, from your shoulders, and pull as the swing lifts you. It lets you do more in less time, as in pull-ups, toes-to-bar and muscle-ups.", "Unless the prescription says strict, kipping is Rx too. It is not a scaling for someone who has no strict pull-up yet." ]
        }


hollow : Word Never
hollow =
    Word.define
        { title = "Hollow"
        , summary = "A long, tight body, bent slightly forward: ribs down and stomach tight."
        , details = [ "Learn it on your back, with your lower back pressed into the floor. It keeps you steady upside down, and is one end of the swing in kipping. The arch is the other." ]
        }


arch : Word Never
arch =
    Word.define
        { title = "Arch"
        , summary = "A long, tight body, bent slightly backward: chest forward and glutes tight."
        , details = [ "Learn it on your stomach, with your chest and legs off the floor. It is the opposite of the hollow, and kipping gets its power from the change between them." ]
        }


practice : Word Never
practice =
    Word.define
        { title = "Practice"
        , summary = "Doing an exercise well below your limit, to get better at it."
        , details = [ "Do it often: a few good pull-ups in every warm-up add up, and one day ten are easy. Add a repetition when it no longer feels like work. A skill block is practice for the main block after it. When it asks for as many as you can, stop before they get sloppy." ]
        }


stretch : Word Never
stretch =
    Word.define
        { title = "Stretch"
        , summary = "An exercise that takes your muscles to their full length."
        , details = [ "The Samson stretch opens your hips and shoulders before you squat. It helps you reach your full range of motion.", "Hold it, or keep moving in and out of it. In a warm-up, keep moving or hold it only briefly, and leave the long holds for after the workout." ]
        }


rangeOfMotion : Word Never
rangeOfMotion =
    Word.define
        { title = "Range of motion"
        , summary = "How far a joint moves in an exercise."
        , details = [ "The full range is what makes a repetition count: below parallel in a squat, and from straight arms to your chin over the bar in a pull-up. When you cannot reach it yet, choose a scaling that lets you." ]
        }


workCapacity : Word Never
workCapacity =
    Word.define
        { title = "Work capacity"
        , summary = "How much work you can do in a given time."
        , details = [ "It has grown when the same workout takes you less time, or feels easier. Metcons build it, and so does a warm-up that you do often." ]
        }


attempt : Word Attempt
attempt =
    Word.define
        { title = "Attempt"
        , summary = "A block as you do it: the prescription, with the options you picked and your changes."
        , details = [ "Two athletes can do the same prescription, one Rx and the other scaled." ]
        }


change : Word Change
change =
    Word.define
        { title = "Change"
        , summary = "A scaling or a substitute that you chose."
        , details = [ "You choose your changes in the briefing, or on the page of an exercise that you open from a workout, one block at a time. Choosing one on that page takes you back to where you came from. The briefing shows what each exercise is done instead of, and takes you back to it." ]
        }


rx : Word Rating
rx =
    Word.define
        { title = "Rx"
        , summary = "Short for “as prescribed”: done exactly as written."
        , details = [ "It is said of a block, not of a workout. You can do the strength Rx and scale the metcon." ]
        }


scaled : Word Rating
scaled =
    Word.define
        { title = "Scaled"
        , summary = "Done with at least one change."
        , details = [ "It can be an easier way to do an exercise, or a substitute for it. You still get a score." ]
        }


rating : Word Rating
rating =
    Word.define
        { title = "Rating"
        , summary = "Whether an attempt is Rx or scaled."
        , details = [ "Any change makes it scaled. The app goes by the changes you chose in the briefing." ]
        }


score : Word Score
score =
    Word.define
        { title = "Score"
        , summary = "How a block went."
        , details = [ "Your time, your rounds and repetitions, your heaviest load, or only that you completed it. The measure decides which. An attempt and its score make a result." ]
        }


measure : Word Measure
measure =
    Word.define
        { title = "Measure"
        , summary = "What the score of a block counts."
        , details = [ "Strength with a prescribed load counts the heaviest. Other main blocks go by their format. A warm-up or a skill block only has to be completed." ]
        }


result : Word BlockResult
result =
    Word.define
        { title = "Result"
        , summary = "An attempt and its score."
        , details = [ "Its rating says whether it was Rx or scaled. A block that you skip has no result." ]
        }


format : Word Format
format =
    Word.define
        { title = "Format"
        , summary = "How a block is timed."
        , details = [ "In for time, AMRAP and rounds with rest, you end each round. In EMOM and intervals, the clock does." ]
        }


forTime : Word Format
forTime =
    Word.define
        { title = "For time"
        , summary = "Finish the rounds as fast as you can, under a cap."
        , details = [ "Your score is your time, or how far you were at the cap. With more than one round, you also get splits." ]
        }


amrap : Word Format
amrap =
    Word.define
        { title = "AMRAP"
        , summary = "As many rounds as possible in a fixed time."
        , details = [ "Your score can be 7 + 14: 7 whole rounds, and 14 repetitions of the next." ]
        }


roundsWithRest : Word Format
roundsWithRest =
    Word.define
        { title = "Rounds with rest"
        , summary = "Do each round at your own pace, then rest for a fixed time."
        , details = [ "You say when the round is done, and the clock counts your rest. It has a cap too." ]
        }


emom : Word Format
emom =
    Word.define
        { title = "EMOM"
        , summary = "A new round starts every minute, or at another fixed time."
        , details = [ "Short for every minute on the minute. Work fast, and you have more time left to rest." ]
        }


intervals : Word Format
intervals =
    Word.define
        { title = "Intervals"
        , summary = "Work and rest in turn, both of a fixed length."
        , details = [ "Tabata is eight times 20 seconds of work and 10 of rest." ]
        }


rest : Word Phase
rest =
    Word.define
        { title = "Rest"
        , summary = "Time to recover."
        , details = [ "In rounds with rest and in intervals, it is the same after every round but the last. In an EMOM, it is what your pace leaves." ]
        }


cap : Word Never
cap =
    Word.define
        { title = "Cap"
        , summary = "The longest a block may take, in for time and in rounds with rest."
        , details = [ "When it comes, stop, even in the middle of a round." ]
        }


split : Word Never
split =
    Word.define
        { title = "Split"
        , summary = "How long you worked on one round, without its rest."
        , details = [ "You get splits when you end the rounds yourself. They show whether you kept your pace." ]
        }


clock : Word Never
clock =
    Word.define
        { title = "Clock"
        , summary = "What takes you through a block."
        , details = [ "It follows a timeline, with cues to follow by ear. After a block it offers the next. A clock without a workout is a timer.", "It goes on while you look at something else, until you stop it. In the Android app, your music pauses with it." ]
        }


timer : Word Never
timer =
    Word.define
        { title = "Timer"
        , summary = "A clock without a workout."
        , details = [ "Choose a format, and use it for anything else you train." ]
        }


phase : Word Phase
phase =
    Word.define
        { title = "Phase"
        , summary = "What the clock wants from you now: get ready, work or rest."
        , details = [ "A cue tells you when the next one begins." ]
        }


timeline : Word Timeline
timeline =
    Word.define
        { title = "Timeline"
        , summary = "A whole format laid out in time."
        , details = [ "It has every phase of every round, in order." ]
        }


cue : Word Cue
cue =
    Word.define
        { title = "Cue"
        , summary = "A sound that says a phase is about to end, or that another has begun."
        , details = [ "You can follow the clock without looking at it. In the Android app, your music gets quieter for it." ]
        }


athlete : Word Never
athlete =
    Word.define
        { title = "Athlete"
        , summary = "Whoever is training. That is you."
        , details = [ "The prescription is the same for every athlete. What you do with it is your attempt." ]
        }


box : Word Never
box =
    Word.define
        { title = "Box"
        , summary = "A CrossFit gym."
        , details = [ "It writes its workouts on the board, a whiteboard that everyone can see." ]
        }


library : Word Never
library =
    Word.define
        { title = "Library"
        , summary = "All that everyone gets: workouts, blocks, exercises, equipment and words."
        , details = [ "The app comes with a copy, and gets what is new by itself. The Library screen lists the exercises and the words, so that you can look one up. The workouts have a screen of their own, and the workout of the day is picked from them, from your own and from composed ones. The wiki explains the words." ]
        }


ownWorkout : Word Never
ownWorkout =
    Word.define
        { title = "Own workout"
        , summary = "A workout that you made. It stays on your phone."
        , details = [ "Make one from nothing, from one in the library, or from a composed workout. A block or an exercise can be your own too." ]
        }


composedWorkout : Word Never
composedWorkout =
    Word.define
        { title = "Composed workout"
        , summary = "A new workout that the app puts together from blocks."
        , details = [ "Every block fits your filter. It starts from a main block, and adds a warm-up and the pairings that there is time for.", "For variety, or when you lack the equipment, a metcon can come with a substitute, as in “Annie with single-unders”. The substitute is then part of the prescription: do it as written, and it is Rx. A skill block for the exercise it replaces makes way for one that practises the substitute, if there is one.", "The workout of the day can be one. You can also have one composed when you make a workout, and save it as your own to keep it." ]
        }


filter : Word Filter
filter =
    Word.define
        { title = "Filter"
        , summary = "What a workout must fit to suit you."
        , details = [ "The time you have, your equipment and your company. The workout of the day, the workouts composed for you and the list of workouts share one filter. It stays until you change it.", "A workout takes no longer than the minutes you have. With 45 minutes or more there is no limit, but it takes at least half of that." ]
        }


workoutOfTheDay : Word Never
workoutOfTheDay =
    Word.define
        { title = "Workout of the day"
        , summary = "The one workout the app picks for today."
        , details = [ "It comes from the library, is an own workout or is a composed workout, and it fits your filter. The same filter and favourites give the same workout all day. Ask for another, and you get the next that fits. The history has those of the days before." ]
        }


history : Word Never
history =
    Word.define
        { title = "History"
        , summary = "The workout of the day on each day before, and the workouts you did."
        , details = [ "It is below the workout of the day. Those you did stand out: a workout is done when the clock ends its last block. If you asked for another workout, the history has the last one you got. Changing your filter changes only today." ]
        }


briefing : Word Never
briefing =
    Word.define
        { title = "Briefing"
        , summary = "What explains a workout before the clock starts."
        , details = [ "It shows every block and what its format means, says whether you do it Rx, and lets you pick options and choose your changes. Today has that of the workout of the day, and every other workout has it on its own page." ]
        }


wiki : Word Never
wiki =
    Word.define
        { title = "Wiki"
        , summary = "The words of training, explained in the app."
        , details = [ "Start with workout, and follow the links. The library lists every word beside the exercises." ]
        }
