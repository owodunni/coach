module Wiki.Glossary exposing (amrap, athlete, attempt, block, box, briefing, cap, change, chipper, clock, company, cue, emom, equipment, exercise, filter, forTime, format, intervals, kind, level, library, load, mainBlock, measure, metcon, note, phase, prescription, rating, repScheme, rest, result, round, roundsWithRest, rx, scaled, scaling, score, set, skill, skillBlock, split, strength, substitute, target, timeline, timer, warmUp, wiki, workout, workoutOfTheDay)

import Clock.Timeline exposing (Cue, Phase, Timeline)
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise, Skill, Substitute)
import Timer.Format exposing (Format)
import Today.Filter exposing (Filter)
import Wiki.Word as Word exposing (Word)
import Workouts.Attempt exposing (Attempt, Change, Rating)
import Workouts.Block exposing (Block, Kind, MainBlock, MainKind)
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription exposing (Prescription, Round)
import Workouts.Score exposing (Measure, Score)
import Workouts.Set exposing (Load, Set, Target)
import Workouts.Workout exposing (Company, Workout)


workout : Word Workout
workout =
    Word.define
        { title = "Workout"
        , summary = "All the training you do in one go."
        , details = [ "It has a name and one or more blocks, in order. The warm-up counts towards its time, and so does every cap in full, so you may be done sooner.", "A box often writes only the strength and the metcon on the board. Such a workout is complete here too." ]
        }


block : Word Block
block =
    Word.define
        { title = "Block"
        , summary = "A piece of a workout, with its own prescription."
        , details = [ "A block is almost a workout of its own, but it goes by its kind instead of a name. Blocks do not hold blocks." ]
        }


kind : Word Kind
kind =
    Word.define
        { title = "Kind"
        , summary = "What a block is for."
        , details = [ "Strength and metcon are the main blocks. The warm-up and the skill blocks lead up to them." ]
        }


warmUp : Word Block
warmUp =
    Word.define
        { title = "Warm-up"
        , summary = "Easy work that raises your heart rate and loosens you up."
        , details = [ "It is a block of its own. A workout has at most one, and it comes first. It counts towards the time you have." ]
        }


skillBlock : Word Block
skillBlock =
    Word.define
        { title = "Skill block"
        , summary = "A block where you practise skills for an exercise that comes later."
        , details = [ "It leads up to a main block, and a main block can have several. Its heading in a workout leaves out the word “block”." ]
        }


mainBlock : Word MainBlock
mainBlock =
    Word.define
        { title = "Main block"
        , summary = "What the workout is about."
        , details = [ "A workout has at least one." ]
        }


strength : Word MainKind
strength =
    Word.define
        { title = "Strength"
        , summary = "Few repetitions, heavy or hard, with time to recover."
        , details = [ "Its score is the heaviest load, if the prescription has one." ]
        }


metcon : Word MainKind
metcon =
    Word.define
        { title = "Metcon"
        , summary = "Work that keeps your heart rate high."
        , details = [ "Short for metabolic conditioning. Its format decides the score." ]
        }


prescription : Word Prescription
prescription =
    Word.define
        { title = "Prescription"
        , summary = "All that a block asks for, as written on the board."
        , details = [ "It is the plan, and stays the same whoever trains. Do exactly this, and the block is Rx. The board is where a box writes its workouts." ]
        }


round : Word Round
round =
    Word.define
        { title = "Round"
        , summary = "One pass through a list of sets, rest included."
        , details = [ "Rounds can differ in repetitions, as in the rep scheme 21-15-9. They can also take turns with different exercises. When there are more rounds than are written down, they start over. A chipper has only one." ]
        }


set : Word Set
set =
    Word.define
        { title = "Set"
        , summary = "One go at one exercise."
        , details = [ "Five deadlifts are a set. Five deadlifts and then five thrusters are two sets, and together they can make a round. A note can say how to do it, such as slowly. A set has no length in time, unless time is its target." ]
        }


target : Word Target
target =
    Word.define
        { title = "Target"
        , summary = "How much to do in a set."
        , details = [ "It can be repetitions, a distance, calories, a time, or as many as you can. A repetition, or rep, is doing the exercise once." ]
        }


load : Word Load
load =
    Word.define
        { title = "Load"
        , summary = "The weight in a set."
        , details = [ "43/30 kg means 43 for men and 30 for women. Heavy leaves the weight to you." ]
        }


note : Word String
note =
    Word.define
        { title = "Note"
        , summary = "What else to know about a set, such as “slow” or “shared”."
        , details = [ "When you choose a scaling, it becomes a note too." ]
        }


repScheme : Word Never
repScheme =
    Word.define
        { title = "Rep scheme"
        , summary = "The targets of rounds that differ only in repetitions."
        , details = [ "21-15-9 means 21 repetitions of each exercise in the first round, then 15, then 9." ]
        }


chipper : Word Never
chipper =
    Word.define
        { title = "Chipper"
        , summary = "A long list of sets that you go through once."
        , details = [ "It has one round, and is often for time. You chip away at it until it is done." ]
        }


company : Word Company
company =
    Word.define
        { title = "Company"
        , summary = "Who the workout is for."
        , details = [ "One athlete, or partners who share the work. Your filter decides which you get." ]
        }


exercise : Word Exercise
exercise =
    Word.define
        { title = "Exercise"
        , summary = "Something you can learn to do, such as a thruster."
        , details = [ "Each has a page that shows how to do it, which skills prepare for it, and its scalings and substitutes." ]
        }


equipment : Word Equipment
equipment =
    Word.define
        { title = "Equipment"
        , summary = "What an exercise needs."
        , details = [ "A workout needs all the equipment of all its blocks." ]
        }


skill : Word Skill
skill =
    Word.define
        { title = "Skill"
        , summary = "A small exercise that prepares for a bigger one."
        , details = [ "Single-unders are a skill for double-unders. It is an exercise like any other: it is a skill only to the bigger one. You practise it in a skill block." ]
        }


scaling : Word String
scaling =
    Word.define
        { title = "Scaling"
        , summary = "A way to make an exercise easier for you."
        , details = [ "Push-ups on your knees, or a lighter load. You scale because of your level. If you lack the equipment, look for a substitute." ]
        }


substitute : Word Substitute
substitute =
    Word.define
        { title = "Substitute"
        , summary = "Another exercise that does a similar job with other equipment, or none."
        , details = [ "You substitute because of your equipment. If the exercise is too hard, look for a scaling." ]
        }


level : Word Never
level =
    Word.define
        { title = "Level"
        , summary = "How far you have come with an exercise."
        , details = [ "The app does not know your level yet, so you choose your scalings yourself, in the briefing." ]
        }


attempt : Word Attempt
attempt =
    Word.define
        { title = "Attempt"
        , summary = "A block as you do it: the prescription, with your changes."
        , details = [ "Two athletes can make different attempts at the same prescription. One can be Rx and the other scaled. Each change belongs to one exercise." ]
        }


change : Word Change
change =
    Word.define
        { title = "Change"
        , summary = "A scaling or a substitute that you chose."
        , details = [ "You choose your changes in the briefing, one block at a time." ]
        }


rx : Word Rating
rx =
    Word.define
        { title = "Rx"
        , summary = "Short for “as prescribed”: done exactly as written."
        , details = [ "It is said of a block, not of a workout: you can do the strength Rx and scale the metcon." ]
        }


scaled : Word Rating
scaled =
    Word.define
        { title = "Scaled"
        , summary = "Done with any change, whether for your level or your equipment."
        , details = [ "A scaling is for your level, and a substitute for your equipment. A scaled attempt still gets a score, and remembers which changes you made." ]
        }


rating : Word Rating
rating =
    Word.define
        { title = "Rating"
        , summary = "Whether an attempt is Rx or scaled."
        , details = [ "Any change makes it scaled. The app goes by the changes you chose in the briefing. If you go lighter once the clock has started, it cannot know." ]
        }


score : Word Score
score =
    Word.define
        { title = "Score"
        , summary = "How a block went."
        , details = [ "Its measure depends on the kind of block and its format. A warm-up or a skill block is only completed. An attempt and its score make a result." ]
        }


measure : Word Measure
measure =
    Word.define
        { title = "Measure"
        , summary = "What the score of a block counts."
        , details = [ "A warm-up or a skill block only has to be completed. In strength with a prescribed load, the heaviest load counts, also when the cap stopped you. In every other block, the format decides. It also does if you leave the heaviest load empty." ]
        }


result : Word BlockResult
result =
    Word.define
        { title = "Result"
        , summary = "An attempt and its score."
        , details = [ "A workout’s result is the results of its blocks. A block that you skip has none. Each result also has a rating: Rx or scaled. The clock shows your results when you are done, but the app does not save them yet." ]
        }


format : Word Format
format =
    Word.define
        { title = "Format"
        , summary = "How a block is timed."
        , details = [ "It decides who ends a round. In for time, AMRAP and rounds with rest, you do. In EMOM and intervals, the clock does. In most blocks, the format also decides the measure of your score." ]
        }


forTime : Word Format
forTime =
    Word.define
        { title = "For time"
        , summary = "Finish the rounds as fast as you can, under a cap."
        , details = [ "Your score is your time, or how far you were at the cap. When there is more than one round, you also see a split for each." ]
        }


amrap : Word Format
amrap =
    Word.define
        { title = "AMRAP"
        , summary = "As many rounds as possible in a fixed time."
        , details = [ "Your score is the rounds you finished, and the extra repetitions you did in the round after them. 7 + 14 means 7 rounds and 14 repetitions of the next. You type the 14 when the time is up." ]
        }


roundsWithRest : Word Format
roundsWithRest =
    Word.define
        { title = "Rounds with rest"
        , summary = "Do each round at your own pace, then rest for a fixed time."
        , details = [ "You say when the round is done, and the clock counts your rest. It has a cap too. Your score is completed, or how far you were at the cap." ]
        }


emom : Word Format
emom =
    Word.define
        { title = "EMOM"
        , summary = "A new round starts every minute, or at another fixed time."
        , details = [ "Short for every minute on the minute. What is left of the round when you are done is your rest, so going faster gives you more of it. The clock shows work throughout, because it cannot know when you are done." ]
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
        , details = [ "It is part of the round it follows. In rounds with rest and in intervals, it is the same after every round, and the last round has none. In an EMOM, it is what your pace leaves. The app cannot rest between the sets of a round yet." ]
        }


cap : Word Never
cap =
    Word.define
        { title = "Cap"
        , summary = "The longest a block may take, in for time and in rounds with rest."
        , details = [ "Time cap in full. When it comes, stop. How far you got is then usually your score." ]
        }


split : Word Never
split =
    Word.define
        { title = "Split"
        , summary = "How long you worked on one round, without its rest."
        , details = [ "You get splits when you end the rounds yourself, as in for time. They show whether you kept your pace." ]
        }


clock : Word Never
clock =
    Word.define
        { title = "Clock"
        , summary = "What takes you through a block, and shows where you are."
        , details = [ "It follows a timeline from phase to phase, with cues to follow by ear. After a block it offers the next. A timer is a clock without a workout." ]
        }


timer : Word Never
timer =
    Word.define
        { title = "Timer"
        , summary = "A clock with a format you choose yourself, and no workout."
        , details = [ "Use it for anything else you train, with the same phases and cues." ]
        }


phase : Word Phase
phase =
    Word.define
        { title = "Phase"
        , summary = "What the clock wants from you now."
        , details = [ "First you get ready, in the ten seconds before a block. Then you work, and in some formats you rest. A cue tells you when the next one begins." ]
        }


timeline : Word Timeline
timeline =
    Word.define
        { title = "Timeline"
        , summary = "A whole format laid out in time."
        , details = [ "It is cut into segments. Each is a stretch spent in one phase of one round." ]
        }


cue : Word Cue
cue =
    Word.define
        { title = "Cue"
        , summary = "A sound that says a phase is about to end, or that another has begun."
        , details = [ "You can follow the clock by ear, without looking at it." ]
        }


athlete : Word Never
athlete =
    Word.define
        { title = "Athlete"
        , summary = "Whoever is training. That is you."
        , details = [ "The prescription is the same for every athlete. Your level and your equipment decide what you change, and that is your attempt." ]
        }


box : Word Never
box =
    Word.define
        { title = "Box"
        , summary = "A CrossFit gym."
        , details = [ "Its workouts are written on the board, a whiteboard on the wall." ]
        }


library : Word Never
library =
    Word.define
        { title = "Library"
        , summary = "The workouts and exercises the app comes with."
        , details = [ "The workout of the day is picked from it. The wiki explains the words it uses." ]
        }


filter : Word Filter
filter =
    Word.define
        { title = "Filter"
        , summary = "What a workout must fit to be picked for you."
        , details = [ "A workout fits when you have the time and all its equipment, and it is for your company." ]
        }


workoutOfTheDay : Word Never
workoutOfTheDay =
    Word.define
        { title = "Workout of the day"
        , summary = "The one workout the app picks for today."
        , details = [ "It is one of those in the library that pass your filter. The same filter gives the same workout all day." ]
        }


briefing : Word Never
briefing =
    Word.define
        { title = "Briefing"
        , summary = "The screen that explains a workout before the clock starts."
        , details = [ "It shows every block of the workout of the day, or of any other workout. It is also where you choose your changes." ]
        }


wiki : Word Never
wiki =
    Word.define
        { title = "Wiki"
        , summary = "The words of training, explained in the app."
        , details = [ "Every word has an article. It shows what the word is made of and where it is used. Start with workout, and follow the links." ]
        }
