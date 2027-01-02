module Wiki.Glossary exposing (abs, amrap, amrapWithRest, arch, athlete, attempt, avoided, benchmark, biceps, block, box, briefing, calisthenics, calves, cap, change, chest, chipper, clock, company, composedWorkout, compoundExercise, coolDown, core, couplet, crossFit, cue, duration, emom, equipment, exercise, favourite, filter, fitness, flow, followAlong, forTime, forearms, format, function, glutes, goal, gymnastics, hamstrings, heavyDay, hiit, hips, history, hollow, hyrox, intensity, intervals, kind, kipping, level, library, load, lowerBack, lowerLegs, mainBlock, measure, metcon, modality, monostructural, muscle, note, obliques, option, ownPace, ownWorkout, pairing, phase, pickingAWorkout, practice, prescription, programming, pull, push, quads, rangeOfMotion, rating, remix, repScheme, rest, result, round, rx, scaled, scaling, score, set, shins, shoulders, skill, skillBlock, source, split, starEquipment, starOrAvoidBlock, starOrAvoidExercise, starOrAvoidWorkout, stimulus, strength, stretch, strict, style, substitute, tabata, target, taskPriority, thighs, timePriority, timeline, timer, transition, traps, triceps, triplet, unbroken, upperBack, variance, volume, warmUp, weightlifting, wiki, workCapacity, workout, workoutOfTheDay, yoga, zone)

import Clock.Timeline exposing (Cue, Phase, Timeline)
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise, Skill, Substitute)
import Exercises.Muscle exposing (Muscle)
import Exercises.Source exposing (Source)
import Exercises.Zones exposing (Zone)
import Id exposing (BlockId)
import Preferences.Preference exposing (Chosen, Preference(..))
import Timer.Format exposing (Format)
import Wiki.Word as Word exposing (Passage(..), Word)
import Workouts.Attempt exposing (Attempt, Change, Rating)
import Workouts.Block exposing (Block, Company, Kind, MainKind)
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Favourites exposing (Favourites)
import Workouts.Filter exposing (Filter)
import Workouts.Prescription exposing (Prescription, Round)
import Workouts.Score exposing (Measure, Score)
import Workouts.Set exposing (Load, Set, Target)
import Workouts.Style exposing (Style)
import Workouts.Workout exposing (Remix, Workout)


workout : Word Workout
workout =
    Word.define
        { title = "Workout"
        , summary = "All the training you do in one go, as one or more blocks."
        , details = [ "It can start with a warm-up and end with a cool-down, and there is always a main block between them. All of it counts towards the time you have. Only a warm-up that the app puts before strength can come on top." ]
        }


block : Word Block
block =
    Word.define
        { title = "Block"
        , summary = "Some of the training in a workout, with its own prescription."
        , details = [ "Heavy deadlifts and then a short AMRAP are two blocks. Each has a name, and a kind that says what it is for. The same block can be in many workouts. It can have a goal, a video, and sources that say where it comes from." ]
        }


pairing : Word BlockId
pairing =
    Word.define
        { title = "Pairing"
        , summary = "Two blocks that go well together."
        , details = [ "Such as practising the hinge, and then heavy deadlifts. The app follows them when it composes a workout." ]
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
        , details = [ "Strength, metcon and flow are the main blocks. The warm-up and the skill blocks prepare you for them, and the cool-down comes after." ]
        }


warmUp : Word Kind
warmUp =
    Word.define
        { title = "Warm-up"
        , summary = "Easy work that raises your heart rate and loosens you up."
        , details = [ "It comes first. A workout can have more than one, such as an easy one and then one that prepares you for the main block.", "A general one fits any workout. A good one works your whole body: a stretch, a squat, something for your core, a push and a pull, each through its full range of motion.", "A specific one prepares you for what comes next, such as squats. Its pairings say which blocks those are.", "Neither should tire you out, which makes a warm-up a good place for practice.", "The app puts one in front of the workout of the day when that has none and there is time. Before strength there always is one, on top of your time if need be, unless you took warm-ups off in the filter. It is not one that you avoid, and has no avoided exercise. Swipe it away in the briefing to remove it, or press its cross on a large screen. Unfold it to get another one. Neither makes a remix. A remix with other blocks than its original gets none, because you chose those." ]
        }


coolDown : Word Kind
coolDown =
    Word.define
        { title = "Cool-down"
        , summary = "Easy work after the last main block, to calm down and loosen up."
        , details = [ "Mostly stretches and foam rolling. This is the place for the long holds that do not belong in a warm-up. Like a warm-up, it only has to be completed.", "Its pairings say which blocks it is for, and one without pairings fits any workout." ]
        }


goal : Word String
goal =
    Word.define
        { title = "Goal"
        , summary = "What to aim for in a block, such as 5–7 rounds, or less than 10 minutes."
        , details = [ "It shows the stimulus in a number. When you expect to be far from it, choose a scaling that brings you closer.", "It is not a target, which is how much to do in one set, and it is not part of the prescription: miss it, and the block is still Rx." ]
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
        , summary = "What the workout is about: strength, a metcon or a flow."
        , details = [ "Every workout has at least one." ]
        }


strength : Word MainKind
strength =
    Word.define
        { title = "Strength"
        , summary = "Few repetitions, heavy or hard, with time to recover."
        , details = [ "With a load, your score is the heaviest you lifted. Without one, also after a substitute, the format decides." ]
        }


metcon : Word MainKind
metcon =
    Word.define
        { title = "Metcon"
        , summary = "Work that keeps your heart rate high."
        , details = [ "Short for metabolic conditioning. Often an AMRAP or for time. It builds your work capacity." ]
        }


flow : Word MainKind
flow =
    Word.define
        { title = "Flow"
        , summary = "A few exercises, chained together without a pause."
        , details = [ "Usually with one piece of equipment, such as a kettlebell, a macebell or a clubbell, which you do not put down in between. It is a main block, and a style of its own. Yoga is a flow too, without equipment, and has its own style.", "Many are a follow-along, because a flow is easier to see than to read." ]
        }


style : Word Style
style =
    Word.define
        { title = "Style"
        , summary = "The tradition a workout comes from, such as CrossFit, Hyrox or HIIT."
        , details = [ "Choose one or more in the filter when you know what you feel like. Without a choice, you can get any of them but yoga, which only comes when you ask for it.", "Every main block has one. When those of a workout have different styles, the workout is CrossFit: heavy deadlifts, and then a Tabata." ]
        }


crossFit : Word Style
crossFit =
    Word.define
        { title = "CrossFit"
        , summary = "Strength, a metcon, or both, and different every day."
        , details = [ "What a box does on most days, as its workout of the day. Its variance is what builds your fitness. Now and then a benchmark comes back, to see how far you have come." ]
        }


hyrox : Word Style
hyrox =
    Word.define
        { title = "Hyrox"
        , summary = "A race with a run before each of its stations, and the training for it."
        , details = [ "The stations are always the same, such as the sled, the rower and the wall ball. So it has less variance than CrossFit." ]
        }


tabata : Word Style
tabata =
    Word.define
        { title = "Tabata"
        , summary = "Eight rounds of 20 seconds of work and 10 of rest, as hard as you can."
        , details = [ "It takes four minutes, with one exercise or a few. Several can follow each other, with more rest between them. The format is intervals.", "Every Tabata is HIIT, but most HIIT is no Tabata. In the filter, each is a choice of its own." ]
        }


hiit : Word Style
hiit =
    Word.define
        { title = "HIIT"
        , summary = "Hard work and rest in turn, often with many exercises."
        , details = [ "Short for high-intensity interval training. The work and the rest can be of any length. With those of a Tabata and few exercises, the style is Tabata." ]
        }


calisthenics : Word Style
calisthenics =
    Word.define
        { title = "Calisthenics"
        , summary = "Strength and skill with your own weight."
        , details = [ "You hold or repeat what is hard for you, such as an L-sit, and rest in between. Instead of more load, you choose a harder exercise.", "The exercises are gymnastics, as in many a metcon. But a metcon without equipment is still CrossFit: it goes by your heart rate, and calisthenics by your strength." ]
        }


yoga : Word Style
yoga =
    Word.define
        { title = "Yoga"
        , summary = "Poses that you hold or move between, with your breath."
        , details = [ "Some stretch you and some take strength, such as the downward dog and the plank. Power yoga has more of the second. The block is a flow, and mostly a follow-along.", "The workout of the day is only yoga when you choose it in the filter. Without a filter, the list of workouts has it too." ]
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
        , details = [ "The next round can be the same, have other exercises, or follow a rep scheme such as 21-15-9. A chipper has only one. The rest can differ between rounds, and there can be none. In an EMOM, one without sets is a rest round." ]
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
        , details = [ "43/30 kg means 43 for men and 30 for women. “Heavy” leaves the weight to you: choose one that is hard for the repetitions you have to do.", "As a guide, coaches call a load light when you can do more than 20 repetitions unbroken, moderate for 6 to 20, and heavy for 5 or fewer. So what is light for one athlete is heavy for another." ]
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


couplet : Word Never
couplet =
    Word.define
        { title = "Couplet"
        , summary = "A block with two exercises."
        , details = [ "Fran is one: thrusters and pull-ups. While you do one exercise, you recover from the other, and that keeps the intensity high." ]
        }


triplet : Word Never
triplet =
    Word.define
        { title = "Triplet"
        , summary = "A block with three exercises."
        , details = [ "Often one of each modality. Most metcons are a couplet or a triplet, and a chipper has more exercises." ]
        }


volume : Word Never
volume =
    Word.define
        { title = "Volume"
        , summary = "How much there is to do in a block, counted in repetitions, distance or calories."
        , details = [ "As a guide, fewer than 50 repetitions in a main block is low, up to 200 is medium, and more is high. For a distance, less than 800 m is low, up to 3200 m is medium, and more is high.", "Look at the exercises too: 100 air squats are far less than 100 thrusters." ]
        }


unbroken : Word Never
unbroken =
    Word.define
        { title = "Unbroken"
        , summary = "All the repetitions of a set in one go, without a pause."
        , details = [ "It also tells you which load to choose. If the first round should be unbroken and you have to stop, it is too heavy." ]
        }


heavyDay : Word Never
heavyDay =
    Word.define
        { title = "Heavy day"
        , summary = "A workout that is about lifting a heavy load, not about time."
        , details = [ "Its main block is strength, such as five times five deadlifts, with plenty of rest." ]
        }


company : Word Company
company =
    Word.define
        { title = "Company"
        , summary = "Who you train with: nobody, or a partner."
        , details = [ "Partners share the work of a block. One such block, and the workout needs a partner. Say in the filter that you have one, and you get only workouts for partners. Alone, you get none of those." ]
        }


exercise : Word Exercise
exercise =
    Word.define
        { title = "Exercise"
        , summary = "Something you can learn to do, such as a thruster."
        , details = [ "On its page a star makes it a favourite, and with the circle with a line through it you avoid it. The page shows how to do it, with a video if there is one, the equipment it needs, the muscles or zones it works, the skills that prepare for it, its scalings, substitutes and sources, and the workouts with it.", "It can be made of two, such as a burpee pull-up, when you count them as one repetition." ]
        }


function : Word Never
function =
    Word.define
        { title = "Function"
        , summary = "What your body does in an exercise."
        , details = [ "Such as push or pull, upwards or forwards, hinge at the hips, squat, or bend and straighten your core. A thruster is a squat and a push, and a pull-up is a pull. We do not write it down for each exercise: its zones say enough.", "Exercises with different functions go well together in one block, as one part of you recovers while another works." ]
        }


zone : Word Zone
zone =
    Word.define
        { title = "Zone"
        , summary = "A part of the body that works in an exercise."
        , details = [ "There are six: thighs, hips, lower legs, push, pull and core. Push and pull are named after what your arms do.", "The main zones are what the exercise is for, and the lesser ones only help. Rowing is for your thighs and hips, and your arms pull a little. A stretch has no zones.", "When we know the muscles of an exercise, its zones follow from those." ]
        }


thighs : Word Zone
thighs =
    Word.define
        { title = "Thighs"
        , summary = "The front of your legs above the knee, which works when your knees bend and straighten."
        , details = [ "Your quads do the work. Squats, lunges and box jumps are for your thighs.", "With a load, a squat needs your hips too." ]
        }


hips : Word Zone
hips =
    Word.define
        { title = "Hips"
        , summary = "Your buttocks and the back of your thighs, which work when you fold forward and stand up straight."
        , details = [ "Your glutes and hamstrings do the work. Deadlifts and kettlebell swings are for your hips.", "You fold in a squat too, but there your thighs do most." ]
        }


lowerLegs : Word Zone
lowerLegs =
    Word.define
        { title = "Lower legs"
        , summary = "Your legs below the knee, which carry you when you run or hop."
        , details = [ "Your calves push you off the floor, and your shins lift your toes. Running and double-unders are for your lower legs." ]
        }


push : Word Zone
push =
    Word.define
        { title = "Push"
        , summary = "Your arms pressing, or holding you up."
        , details = [ "Your chest, shoulders and triceps do the work. Push-ups, presses and handstands count as push.", "Its opposite is pull, so the two go well together: one recovers while the other works." ]
        }


pull : Word Zone
pull =
    Word.define
        { title = "Pull"
        , summary = "Your arms pulling, or holding on."
        , details = [ "Your upper back, traps, biceps and forearms do the work. Pull-ups, rows and rope climbs count as pull. A load that hangs from your hands counts too.", "Its opposite is push." ]
        }


core : Word Zone
core =
    Word.define
        { title = "Core"
        , summary = "The front, sides and lower back of your trunk, which bend it or keep it straight."
        , details = [ "Your abs, obliques and lower back do the work. Sit-ups and toes-to-bar bend it, a back extension straightens it, and a plank keeps it straight.", "It helps in many other exercises, as it carries the force between your legs and your arms." ]
        }


muscle : Word Muscle
muscle =
    Word.define
        { title = "Muscle"
        , summary = "What does the work in a zone, such as your quads in your thighs."
        , details = [ "The main muscles are what the exercise is for, and the lesser ones only help. A thruster is for your quads and shoulders, and your glutes and abs help. One name can stand for a few that work together.", "We do not know the muscles of every exercise yet. Until then, its picture shows all those of its zones. A workout shows those of its main blocks together." ]
        }


quads : Word Muscle
quads =
    Word.define
        { title = "Quads"
        , summary = "The front of your thighs. They straighten your knees."
        , details = [ "Short for quadriceps, four muscles that work together. They stand you up from a squat, with help from your glutes." ]
        }


glutes : Word Muscle
glutes =
    Word.define
        { title = "Glutes"
        , summary = "Your buttocks. They straighten your hips."
        , details = [ "Short for gluteal muscles. They finish a deadlift and a kettlebell swing, together with your hamstrings." ]
        }


hamstrings : Word Muscle
hamstrings =
    Word.define
        { title = "Hamstrings"
        , summary = "The back of your legs, from your hips to your knees."
        , details = [ "They straighten your hips together with your glutes, and bend your knees. You feel them pull tight when you fold forward with straight legs." ]
        }


lowerBack : Word Muscle
lowerBack =
    Word.define
        { title = "Lower back"
        , summary = "The muscles along the lower part of your spine. They keep it straight."
        , details = [ "In a deadlift they hold your back flat while your glutes and hamstrings lift. Your abs do the same from the front." ]
        }


calves : Word Muscle
calves =
    Word.define
        { title = "Calves"
        , summary = "The back of your lower legs. They push you up onto your toes."
        , details = [ "They work in every step of a run and every jump over a rope. The shins are on the other side." ]
        }


shins : Word Muscle
shins =
    Word.define
        { title = "Shins"
        , summary = "The front of your lower legs. They lift your toes."
        , details = [ "They lower your foot gently when you land on your heel in a run. The calves do the opposite." ]
        }


chest : Word Muscle
chest =
    Word.define
        { title = "Chest"
        , summary = "The front of your upper body. It brings your arms forward and together."
        , details = [ "It pushes you off the floor in a push-up, together with your triceps." ]
        }


shoulders : Word Muscle
shoulders =
    Word.define
        { title = "Shoulders"
        , summary = "The muscles around the top of your arms. They lift your arms."
        , details = [ "They press a barbell over your head, together with your triceps, and carry you in a handstand." ]
        }


triceps : Word Muscle
triceps =
    Word.define
        { title = "Triceps"
        , summary = "The back of your upper arms. They straighten your elbows."
        , details = [ "They finish every press and push-up. The biceps do the opposite." ]
        }


upperBack : Word Muscle
upperBack =
    Word.define
        { title = "Upper back"
        , summary = "The sides of your back, from your armpits to your waist. They pull your arms down and back."
        , details = [ "They lift you in a pull-up, together with your biceps, and do most of a row. Your lats are the biggest of them." ]
        }


traps : Word Muscle
traps =
    Word.define
        { title = "Traps"
        , summary = "The muscles from your neck to your shoulders and down the middle of your back. They lift your shoulders and draw them back."
        , details = [ "Short for trapezius. They shrug the bar up in a clean or a snatch, and work with your upper back in a row." ]
        }


biceps : Word Muscle
biceps =
    Word.define
        { title = "Biceps"
        , summary = "The front of your upper arms. They bend your elbows."
        , details = [ "They work with your upper back in a pull-up, and help it in a row. The triceps do the opposite." ]
        }


forearms : Word Muscle
forearms =
    Word.define
        { title = "Forearms"
        , summary = "Your arms below the elbow. They close your hands."
        , details = [ "They are your grip: on the bar, the kettlebell and the rope. In a long hang they often tire before your upper back does." ]
        }


abs : Word Muscle
abs =
    Word.define
        { title = "Abs"
        , summary = "The front of your trunk. They bend you forward, and keep you from leaning back."
        , details = [ "Short for abdominal muscles. They bend you in a sit-up and keep you straight in a plank, together with your obliques." ]
        }


obliques : Word Muscle
obliques =
    Word.define
        { title = "Obliques"
        , summary = "The sides of your trunk. They turn you and bend you sideways, or keep you from it."
        , details = [ "They work with your abs, all the more when a load is on one side, as in dumbbell snatches." ]
        }


modality : Word Never
modality =
    Word.define
        { title = "Modality"
        , summary = "What sort of work an exercise is: weightlifting, gymnastics or monostructural."
        , details = [ "Helen has all three: running, kettlebell swings and pull-ups." ]
        }


weightlifting : Word Never
weightlifting =
    Word.define
        { title = "Weightlifting"
        , summary = "The modality of moving a load, such as a barbell."
        , details = [ "Deadlifts, thrusters and kettlebell swings, for example. The load decides how hard it is." ]
        }


gymnastics : Word Never
gymnastics =
    Word.define
        { title = "Gymnastics"
        , summary = "The modality of moving your own body."
        , details = [ "Push-ups, pull-ups and air squats belong to it, not only what you see gymnasts do. It needs no load.", "Calisthenics is the style that builds strength with it." ]
        }


monostructural : Word Never
monostructural =
    Word.define
        { title = "Monostructural"
        , summary = "The modality of repeating one motion, to raise your heart rate."
        , details = [ "Such as running, rowing, cycling or jumping rope. Many call it cardio." ]
        }


compoundExercise : Word Never
compoundExercise =
    Word.define
        { title = "Compound exercise"
        , summary = "An exercise that uses several joints and many muscles at once."
        , details = [ "A thruster takes a load from a squat to over your head, so you do much work in little time. Its opposite is an isolation exercise, such as a biceps curl, which trains one muscle and adds little to a metcon." ]
        }


equipment : Word Equipment
equipment =
    Word.define
        { title = "Equipment"
        , summary = "What an exercise needs, such as a barbell."
        , details = [ "A workout needs the equipment of all its blocks. Where a set has options, you need the equipment of only one. When you lack it, a substitute can take the place of the exercise. Say what you have in the filter, or open your profile. Both have a list, in groups such as free weights, where you can also star your favourites." ]
        }


favourite : Word Favourites
favourite =
    Word.defineInPassages
        { title = "Favourite"
        , summary = "Equipment, an exercise, a block or a workout that you like."
        , details =
            [ About Favourite
                [ "Star an exercise, a block or a workout on its own page or in a list. Your favourites are above the lists of exercises, blocks and workouts, and in the list as well. There is more about each: star or avoid an exercise, star or avoid a block, star or avoid a workout, and star equipment."
                , "A favourite workout, or one with something you starred, has six times the chance in the last step of picking a workout. It is still by chance, so you also get workouts without your favourite, and it never brings back one like yesterday’s while there is another. Today’s workout stays when you star something other than equipment."
                , "Two favourites in a workout count as one."
                ]
            ]
        }


avoided : Word Chosen
avoided =
    Word.defineInPassages
        { title = "Avoided"
        , summary = "An exercise, a block or a workout that you do not want in the workout of the day."
        , details =
            [ About Avoided
                [ "Press the circle with a line through it on its page. To find what you avoid again, choose “Avoided” in the list of exercises, blocks or workouts. Press the circle in any list to stop avoiding it."
                , "The same thing cannot be a favourite too: take one back before you choose the other."
                , "What you get instead is different for each. It is in star or avoid an exercise, star or avoid a block and star or avoid a workout. How the workout of the day is chosen from what is left is explained in picking a workout."
                , "You still find every workout in the list of workouts, and can start it from there."
                ]
            ]
        }


starEquipment : Word Never
starEquipment =
    Word.defineInPassages
        { title = "Star equipment"
        , summary = "How to use equipment you like more often in the workout of the day."
        , details =
            [ About Favourite
                [ "Star it in the filter or in the list that your profile leads to, and it is a favourite: every workout that needs it has six times the chance in the last step of picking a workout. In a warm-up it does not count."
                , "It then counts as equipment you have. Uncheck it when you do not have it with you, and the star stays."
                , "A composed workout normally has half the chance of one from the library. Say you star the dumbbell, and a composed workout has a dumbbell exercise as a substitute. Then it has three times the chance of the workout from the library without it."
                ]
            , General
                [ "Equipment has no icon to avoid it: uncheck it, and a substitute takes the place of an exercise that needs it, or you get another workout."
                ]
            ]
        }


starOrAvoidExercise : Word Never
starOrAvoidExercise =
    Word.defineInPassages
        { title = "Star or avoid an exercise"
        , summary = "How to get an exercise more often in the workout of the day, or never."
        , details =
            [ About Favourite
                [ "Star it, and it is a favourite: every workout with it has six times the chance in the last step of picking a workout. It also has a star in a briefing. In a warm-up it does not count, because nearly every workout gets one."
                ]
            , About Avoided
                [ "An avoided exercise is only this exercise: when you avoid burpees, you still get burpee pull-ups, which are another one. It is left out of every kind of block, also of the warm-up. A substitute takes its place, as in “Bert with up-downs”. The block is scaled then, because it is not as prescribed. The briefing says what the substitute is instead of, and you can take that back. In a composed workout the substitute is part of the prescription, so that is still Rx. Only one that you starred is changed like any other."
                , "Lacking the equipment works the same way. When there is no substitute that you can do, or the workout needs more than two, it is left out before the first step. A strength block never gets one, because it is about its exercise, and neither does a follow-along, because a video goes on as it is. Where a set has options, one that you do not avoid is enough."
                ]
            , General
                [ "Your profile leads to the exercises you starred, and to those you avoid."
                ]
            ]
        }


starOrAvoidBlock : Word Never
starOrAvoidBlock =
    Word.defineInPassages
        { title = "Star or avoid a block"
        , summary = "How to get a block more often in the workout of the day, or never."
        , details =
            [ About Favourite
                [ "Star it, and it is a favourite: every workout with it has six times the chance in the last step of picking a workout. A warm-up that you starred counts too."
                , "A main block still waits its turn: once you did it or were shown it, you get others for seven days, as long as others are left."
                ]
            , About Avoided
                [ "What happens to an avoided block depends on its kind. A workout with a main block that you avoid is left out before the first step. For a warm-up or a cool-down, the workout stays and gets another one, and for a skill block other practice that goes with it. When none fits, it goes without."
                ]
            ]
        }


starOrAvoidWorkout : Word Never
starOrAvoidWorkout =
    Word.defineInPassages
        { title = "Star or avoid a workout"
        , summary = "How to get a workout more often as the workout of the day, or never."
        , details =
            [ About Favourite
                [ "Star it, and it is a favourite: it has six times the chance in the last step of picking a workout. When it is the workout of the day, it also has a star beside its name. The star is for that workout alone, not for your remix of it, which has a star of its own."
                , "It still waits its turn: once you did it or were shown it, you get others for seven days, as long as others are left."
                , "The star of a composed workout keeps it: you find it in the list of workouts, and it can be the workout of the day again on any day, until you take the star away or one of its blocks is gone."
                ]
            , About Avoided
                [ "An avoided workout is left out before the first step. So it is never the workout of the day, but its blocks can still be in others, and so can your remix of it. A composed workout cannot be avoided, only its blocks."
                ]
            ]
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
        , details = [ "Push-ups on your knees, a lighter load or fewer repetitions. It fits your level and keeps the stimulus, and is still the same exercise. To do another one, choose a substitute.", "Choose it in the briefing. It is a change, so the block is scaled then.", "Some fit the exercise wherever you do it. A set can also have a smaller target, which is meant for that block: 45 instead of 60." ]
        }


substitute : Word Substitute
substitute =
    Word.define
        { title = "Substitute"
        , summary = "Another exercise that can take the place of this one."
        , details = [ "It does a similar job, at best with the same zones. Choose it when you lack the equipment, when the exercise is too hard, or to do something else for once.", "You may have to do more or less of it. “Single-unders (2×)” means two for each double-under, so 30 become 60. A time stays the same. The load is gone, because that of one exercise says nothing about another.", "Choose it in the briefing. It is a change, so the block is scaled then. The app puts one in the workout of the day for an exercise that you lack the equipment for, or avoid. For equipment it does so in the list of workouts too, when you use the filter. A workout gets two at most, besides those in a warm-up that the app adds, because with more it would be another workout. When it needs more, it is left out. The briefing says what it is instead of, and one tap takes it back. Only in a composed workout can one be part of the prescription." ]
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
        , summary = "By your muscles alone, without a swing or a push from your legs."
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
        , details = [ "Learn it on your stomach, with your chest and legs off the floor. It is the opposite of the hollow, and kipping gets its power from going from one to the other." ]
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
        , details = [ "The Samson stretch opens your hips and shoulders before you squat. It helps you reach your full range of motion.", "Hold it, or keep moving in and out of it. In a warm-up, keep moving or hold it only briefly, and leave the long holds for the cool-down." ]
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
        , details = [ "You choose your changes in the briefing, or on the page of an exercise that you open from a workout, one block at a time. Choosing one on that page takes you back to where you came from. Your first change to a workout makes a remix of it, and so does adding or removing a block. The briefing shows what each exercise is done instead of, and takes you back to it." ]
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
        , details = [ "It can be an easier way to do an exercise, or a substitute for it, also one that the app put in because you lack the equipment, or avoid the exercise. You still get a score." ]
        }


rating : Word Rating
rating =
    Word.define
        { title = "Rating"
        , summary = "Whether an attempt is Rx or scaled."
        , details = [ "Any change makes it scaled. The app goes by the changes you chose in the briefing. A block that you stop halfway has none, because nobody can say yet what it would have been." ]
        }


score : Word Score
score =
    Word.define
        { title = "Score"
        , summary = "How a block went."
        , details = [ "Your time, your rounds and repetitions, your heaviest load, or only that you completed it. The measure decides which. If you stop early, it is how far you were. An attempt and its score make a result." ]
        }


measure : Word Measure
measure =
    Word.define
        { title = "Measure"
        , summary = "What the score of a block counts."
        , details = [ "Strength with a load counts the heaviest, unless a substitute took the load away from every set. Other main blocks go by their format. A warm-up, a skill block or a cool-down only has to be completed." ]
        }


result : Word BlockResult
result =
    Word.define
        { title = "Result"
        , summary = "An attempt and its score."
        , details = [ "Its rating says whether it was Rx or scaled, and below it you see what you changed. Stop a block halfway, and the result says how far you were. A block that you skip has none. Your results are saved on your phone. Your history says how each workout went, and your profile shows what you trained in the last seven days. The app also goes by them in picking a workout.", "When you did a main block before, the briefing says what your best was, and when. Your best is the shortest time, the most rounds and repetitions or the heaviest load, and finishing beats the cap. Only the same work counts, also when you did it in another workout. Rx and scaled are not the same: your best is Rx if you ever did it so, and scaled if not. When you make the same changes as before, it is your best with these changes. Of a block that you only complete, it says when you last did it.", "The page of a main block has all your results of it, but not when you stopped within two minutes. A block that you stopped is never your best." ]
        }


format : Word Format
format =
    Word.define
        { title = "Format"
        , summary = "How a block is timed."
        , details = [ "In for time, AMRAP and at your own pace, you end each round. In EMOM and intervals, the clock does. In a follow-along, there is a video instead of the clock." ]
        }


forTime : Word Format
forTime =
    Word.define
        { title = "For time"
        , summary = "Finish the rounds as fast as you can, under a cap."
        , details = [ "Your score is your time, or how far you were at the cap. With more than one round, you also get splits.", "There can be rest between the rounds, or between some of them. It counts towards your time." ]
        }


amrap : Word Format
amrap =
    Word.define
        { title = "AMRAP"
        , summary = "As many rounds as possible in a fixed time."
        , details = [ "Your score can be 7 + 14: 7 whole rounds, and 14 repetitions of the next.", "When rests interrupt it, it is an AMRAP with rest." ]
        }


amrapWithRest : Word Format
amrapWithRest =
    Word.define
        { title = "AMRAP with rest"
        , summary = "One AMRAP, with rests that interrupt it. After each rest, you go on where you stopped."
        , details = [ "5 × 2:00 with 1:00 rest is two minutes of work, five times, with a minute of rest in between. If the time stops you after 3 of 4 box jumps, you start with the fourth when the rest is over. You do not start the round again.", "You get one score for all the work together, such as 9 + 4: 9 whole rounds, and 4 repetitions of the next. If you start over after every rest, the format is intervals." ]
        }


ownPace : Word Format
ownPace =
    Word.define
        { title = "At your own pace"
        , summary = "Do a number of rounds without a hurry, often with a fixed rest after each."
        , details = [ "You say when the round is done, and the clock counts your rest. The rest can differ between rounds, or be left out: then the next round starts at once. It has a cap too.", "In some blocks the clock ends a round that is only a time, such as a hold of ten seconds: it counts down, and your rest starts by itself. You can still end it early.", "It suits strength, a warm-up and a cool-down. When your time is the score, the format is for time." ]
        }


emom : Word Format
emom =
    Word.define
        { title = "EMOM"
        , summary = "A new round starts every minute, or at another fixed time."
        , details = [ "Short for every minute on the minute. Work fast, and you have more time left to rest.", "The rounds can take turns: one exercise each, then a rest round, and start over." ]
        }


intervals : Word Format
intervals =
    Word.define
        { title = "Intervals"
        , summary = "Work and rest in turn, both of a fixed length."
        , details = [ "A Tabata has the best known ones: eight times 20 seconds of work and 10 of rest." ]
        }


followAlong : Word Format
followAlong =
    Word.define
        { title = "Follow-along"
        , summary = "A video takes you through the block, instead of the clock."
        , details = [ "The video fills the screen, and there are no cues. When it ends, the block is completed. It stops when you look at something else, and goes on from there when you come back. It needs a network.", "The briefing lists the exercises that are in it, when we know them." ]
        }


taskPriority : Word Never
taskPriority =
    Word.define
        { title = "Task priority"
        , summary = "The work is fixed, and how long it takes is up to you."
        , details = [ "The formats for time and at your own pace have it. Getting it done pushes you, so most CrossFit workouts are like this. Choose your scalings so that you finish in about the duration it is meant to have." ]
        }


timePriority : Word Never
timePriority =
    Word.define
        { title = "Time priority"
        , summary = "The time is fixed, and how much you do in it is up to you."
        , details = [ "An AMRAP has it, and so do intervals. An EMOM fixes both. The opposite is task priority." ]
        }


duration : Word Never
duration =
    Word.define
        { title = "Duration"
        , summary = "How long a block takes."
        , details = [ "As a guide, a main block is very short under 5 minutes, short up to 10, moderate up to 20, and long after that. Most metcons take 8 to 15 minutes: short enough for a high intensity, and long enough for some volume.", "To estimate it with task priority, add up the time for each set in a round and the transitions, and multiply by the number of rounds. Add some more, because you get tired. With time priority, divide the time by that of one round, and you know about how many rounds to expect." ]
        }


transition : Word Never
transition =
    Word.define
        { title = "Transition"
        , summary = "The time it takes to get from one exercise to the next."
        , details = [ "Often 10 to 15 seconds. Put your equipment close together to keep it short." ]
        }


rest : Word Phase
rest =
    Word.define
        { title = "Rest"
        , summary = "Time to recover."
        , details = [ "In intervals, it is the same after every round but the last. In for time and at your own pace, the prescription says how long it is after each round, if there is any. In an EMOM, it is what your pace leaves." ]
        }


cap : Word Never
cap =
    Word.define
        { title = "Cap"
        , summary = "The longest a block may take, in for time and at your own pace."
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
        , details = [ "It follows a timeline, with cues to follow by ear. After a block it offers the next. A clock without a workout is a timer.", "When the workout has a video, that fills the screen with the clock above it. The clock starts with the video, and then goes on by itself: pause the video while you do your sets. Make the video smaller to see the whole clock, or close it to do without.", "It goes on while you look at something else, until you stop it. There is only one, so Coach asks before another takes its place. In the Android app, your music pauses with it. In a browser it makes no sound while you are in another app, but it shows the right time when you come back." ]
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
        , summary = "A sound that says a phase is about to end, that another has begun, or that the block is over."
        , details = [ "You can follow the clock without looking at it. In the Android app, your music gets quieter for it." ]
        }


programming : Word Never
programming =
    Word.define
        { title = "Programming"
        , summary = "Deciding what to train, day after day."
        , details = [ "A coach begins with what a workout is for: its duration, functions, load and volume, whether it is a couplet, a triplet or a chipper, and whether it has task priority or time priority or is a heavy day. Then come the rounds and the rep scheme, a check that they fit it, and the scalings.", "Good programming has variance and intensity, and together they build fitness. In this app you need not do it yourself: it gives you a workout of the day with variance in mind, and you adapt it to you." ]
        }


fitness : Word Never
fitness =
    Word.define
        { title = "Fitness"
        , summary = "How much work you can do, whatever the work is and however long it takes."
        , details = [ "You can lift something heavy, and also run ten kilometres. CrossFit defines it as work capacity across broad time and modal domains: any duration, and every modality. The point is to build as much as you can, and to keep it all your life." ]
        }


variance : Word Never
variance =
    Word.define
        { title = "Variance"
        , summary = "Training something else than on the days before."
        , details = [ "Vary the load, the volume, the duration, the zones and the modality. After a day with running, deadlifts and push-ups, you could squat or pull, lift heavy, or do something very short or very long. It is chosen with care, not random. What the app does for it is explained in picking a workout." ]
        }


intensity : Word Never
intensity =
    Word.define
        { title = "Intensity"
        , summary = "How much work you do in how little time, compared with what you are capable of."
        , details = [ "Work divided by time is power. Most of what you gain from a metcon comes from a high intensity, and what is high for you can be low for another athlete.", "A short duration, compound exercises, and a couplet or a triplet whose exercises have different functions all help to keep it high." ]
        }


stimulus : Word Never
stimulus =
    Word.define
        { title = "Stimulus"
        , summary = "What a block is meant to do to you."
        , details = [ "It comes from the load, the volume, the duration and the functions. Fran should be fast and leave you out of breath. If the load makes it slow, you did the same work but missed the stimulus.", "When you adapt a block, keep its stimulus: with the right scaling, two athletes with other loads are done at about the same time." ]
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
        , details = [ "It does its own programming, and writes its workouts on the board, a whiteboard that everyone can see. Its workout of the day is the same for everyone who comes." ]
        }


library : Word Never
library =
    Word.define
        { title = "Library"
        , summary = "All that everyone gets: workouts, blocks, exercises, equipment and words."
        , details = [ "The app comes with a copy, and gets what is new by itself. The Exercises screen lists the exercises, so that you can look one up, and the words when you choose those. Your favourites are above the list, and in it as well. It can show only the exercises for a zone, those with the equipment you choose, your favourites or what you avoid. The workouts have a screen of their own, and the workout of the day is picked from them, from your own and from composed ones. The wiki explains the words." ]
        }


ownWorkout : Word Never
ownWorkout =
    Word.define
        { title = "Own workout"
        , summary = "A workout that is only yours. It stays on your phone."
        , details = [ "Change an exercise of any workout, or add or remove a block, and you have one: a remix. You can delete it on its page, but a favourite only once you take its star away." ]
        }


remix : Word Remix
remix =
    Word.define
        { title = "Remix"
        , summary = "A workout with your changes, saved as one of your own."
        , details = [ "Change one exercise of Cindy, or add a block to it, and you have a remix of Cindy, named after what you changed. It leads back to its original, which stays as it was. A workout can have several, and any of them can be the workout of the day.", "Open a block from the list of blocks to add it to the workout of the day. Remove one there, or swipe it away in the briefing. The last main block has to stay.", "What you change in a remix is saved in it. Change everything back, and the remix is gone. Picking an option makes none, because the workout offers it." ]
        }


benchmark : Word Never
benchmark =
    Word.define
        { title = "Benchmark"
        , summary = "A well-known workout that you do again months later, to see whether you have got better."
        , details = [ "Fran, Cindy, Helen, Annie, Angie, Grace and Chelsea are some of them. Boxes all over the world do these, and call them the Girls.", "Do it Rx, and you can compare your score with that of anyone else, and with your own of last time. When you scale it, do it the same way the next time.", "In this app, a benchmark is a workout like any other, and you find it by its name in the list of workouts. Do it again, and the briefing says what your best result was." ]
        }


composedWorkout : Word Never
composedWorkout =
    Word.define
        { title = "Composed workout"
        , summary = "A new workout that the app puts together from blocks."
        , details = [ "Every block fits your filter. It starts from a main block, and adds a warm-up, the pairings and a cool-down, for as long as there is time.", "For variety, when you lack the equipment or for an avoided exercise, a metcon can come with a substitute, as in “Annie with single-unders”. The substitute is then part of the prescription: do it as written, and it is Rx. A skill block for the exercise it replaces makes way for one that practises the substitute, if there is one.", "The workout of the day can be one. It has half the chance of one from the library, or of your own, that needs no substitute, unless it needs a favourite and the other does not. A substitute can bring in that favourite. There is more about that in picking a workout. Today says so when you get one. You find it as the workout of the day and in your history. Star it to keep it: then it is in the list of workouts too, and can come back on any day. Change an exercise of it, and it is saved as your remix." ]
        }


filter : Word Filter
filter =
    Word.define
        { title = "Filter"
        , summary = "What a workout must fit to suit you."
        , details = [ "The time you have, your equipment, your company, the styles you want, and whether you want a warm-up, a skill block and a cool-down. With a partner, only workouts for partners fit, and alone, none of those. The workout of the day, the workouts composed for you and the list of workouts share one filter. It stays until you choose something else. The Exercises screen has filters of its own.", "A workout takes no longer than the minutes you have, but the workout of the day can have a warm-up on top. It takes at least half of them, so that you do not get four minutes of work when you have half an hour. With ≤15, it can be as short as it likes, and with an hour or more, it takes longer than 45 minutes. Choose several times, and a workout has to fit only one of them. Choose them all, and any length will do, as when you choose none.", "Your equipment leaves out less than you may think: when you lack it for an exercise, a substitute that you can do takes its place, as in “Annie with jumping jacks”. When there is none, or the workout needs more than two, it does not fit. Strength never gets one.", "Warm-ups, skill blocks and cool-downs are chosen until you take them off. A workout that has one you took off does not fit, and the app puts none in: without warm-ups, there is none before strength either.", "Clear it, and the list shows every workout as prescribed. Your equipment stays, and the workout of the day still goes by it.", "Usually many workouts fit. Which of them you get is explained in picking a workout." ]
        }


pickingAWorkout : Word Never
pickingAWorkout =
    Word.defineInPassages
        { title = "Picking a workout"
        , summary = "How the app chooses the workout of the day from all that fit your filter."
        , details =
            [ General
                [ "It takes four steps. You can go through them on the wheel below, and star or avoid something to see what happens."
                ]
            , About Avoided
                [ "What you avoid counts before the steps, just like your filter. A workout that does not fit the filter is left out. So is one that you avoid, and one with a main block that you avoid. An avoided warm-up, cool-down or skill block makes way for another, and the workout stays. A substitute takes the place of an exercise that you avoid, or lack the equipment for. When there is none that you can do, or the workout needs more than two, it is left out too."
                ]
            , General
                [ "First, it is not like yesterday’s: it has another main block, and of the main zones of the two together, fewer than half are in both. That goes for the workout of the day you got yesterday, also when you skipped it, and for what you did instead."
                , "Second, it has no main block that you did or were shown in the last seven days."
                , "Third, it goes for other zones than you trained in the three days before, and a little for another load and duration. The half that differs most stays."
                , "Fourth, it is picked by chance from what is left. One from the library, or your own, has twice the chance of a composed workout, or of one with a substitute that the app put in."
                ]
            , About Favourite
                [ "Your favourites count only in this last step. A favourite workout has six times the chance, and so has every workout with a favourite block, exercise or equipment in it. Two in a workout count as one. The exercises and the equipment of the warm-up do not count, but a warm-up that you starred does. In the steps before, a favourite waits like any other workout, so that you do not get the same one every day."
                ]
            , General
                [ "As long as something is left, there is one for today. When they are all from the last seven days, the one from longest ago comes back, and the very one you got yesterday only when nothing else fits."
                , "Ask for another workout, and you get the others in turn: what else is left after the four steps, then the other half, then what is from the last seven days, and at last what is like yesterday’s."
                , "The same filter, favourites and what you avoid give the same workout all day. Another workout that you do today counts from tomorrow."
                ]
            ]
        }


workoutOfTheDay : Word Never
workoutOfTheDay =
    Word.define
        { title = "Workout of the day"
        , summary = "The one workout for today, also called the WOD."
        , details = [ "It is at the heart of CrossFit: a box writes a new one on the board every day, the same for everyone. In this app, it is picked for you. Open the app, and there it is, so that you need not plan anything. It stays all day, also after you did it, unless you choose another filter or star other equipment. When you avoid it, or an exercise or main block that it has, you get another, but not once you did it. When you avoid its warm-up, only that changes. Taking that back can change it too, unless you changed the workout yourself. If you want something else, ask for another workout. The history has those of the days before.", "It always fits your filter, which says what suits you today:", "Time: how long you have. With 30 minutes, the workout takes no longer than that, and at least 15. Choose several times, and it fits one of them. Choose none, and any length will do.", "Style: what you feel like: CrossFit, Hyrox, Tabata, HIIT or flow. Choose none, and you can get any of them.", "Equipment: what you have. You never need anything else: where a set has options, one that you can do is enough, and otherwise a substitute can take the place of the exercise. Star a favourite to get it more often. Until you say what you have, you get workouts without equipment.", "Company: whether you train alone or with a partner. With one, you get only workouts for partners.", "Besides the main blocks: whether a workout can have a warm-up, a skill block and a cool-down. Take one off, and you get none.", "It never has what you avoid. Something else takes its place, or you get another workout. A workout, block or exercise that you star comes more often.", "What fits is from the library, an own workout, or a composed workout that the app puts together for you. Which of them you get is explained in picking a workout.", "When it has no warm-up, it gets one that fits, if there is time. Before strength it always gets one, on top of your time when it has to be, unless you took warm-ups off in the filter." ]
        }


history : Word Never
history =
    Word.define
        { title = "History"
        , summary = "The workout of the day on each day before, and the workouts you did."
        , details = [ "It is below the workout of the day. Today is in it once you did a workout, with all you did today. Those you did stand out: a workout is done when the clock ends its last block, and belongs to the day you started it. If you asked for another workout, the history has the last one you got. Another filter counts only for today. A day on which you did not open the app is not there. Below the name of a workout is the result of each main block, unless you stopped that within two minutes. A workout that you stopped has its results too, but does not stand out. The next workouts of the day go by it, so that you get something else: that is explained in picking a workout." ]
        }


briefing : Word Never
briefing =
    Word.define
        { title = "Briefing"
        , summary = "What explains a workout before the clock starts."
        , details = [ "It shows every block at a glance. A tap unfolds a warm-up, a skill block or a cool-down, and the format leads to what it means. It says whether you do it Rx, and lets you pick options, choose your changes and star an exercise. You can swipe a block away to remove it, and get another warm-up when the app put one in. Today has that of the workout of the day, and every other workout has it on its own page." ]
        }


wiki : Word Never
wiki =
    Word.define
        { title = "Wiki"
        , summary = "The words of training, explained in the app."
        , details = [ "Start with workout, and follow the links. The Exercises screen lists them all when you choose the words." ]
        }
