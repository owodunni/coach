# Saving results

How we keep what you did, and what we do with it. The goal is to pick better workouts from what you
did before, and to show you how you are doing.

**Save the facts, and work out the rest when it is needed.** Duration and what you trained
all follow from what was done. If they are not saved, we can change our mind about how to
count them, and older results count too. A fact that was not saved is gone.

## What is saved

A result for each block, in the file `results`, by `Workouts/Results.elm`:

| What                       | Why                                                              |
| -------------------------- | ---------------------------------------------------------------- |
| When the block started     | Tells results apart, also when you do a workout twice in a day   |
| The date on the phone      | "Yesterday" is by your own calendar. Travelling must not move it |
| The workout: id and name   | To show it in the history, also when it is gone                  |
| The block, as it was       | The library changes, and you can delete your own                 |
| The names of its exercises | You can delete your own, and then the id says nothing            |
| Your picks and changes     | Rx or scaled, and what you really did                            |
| The score, and the splits  | Your best, and your pace                                         |

The zones of its exercises are _not_ saved, but looked up by id. When we
correct an exercise, every older result is right too.

The app does not ask for the load you used, except after strength with a load, where it is the score. So we only know
what was prescribed, and that you went lighter, but not by how much.

A block takes about half a kilobyte. Two blocks a day for 300 days is less than half
a megabyte a year, and a browser keeps about five. One file will do for years.

## When it is saved

At the end of a block, and also while you do it: at every round, every minute, when you pause or stop, and when you
type a part of the score. Each time replaces the one before, by when the block started. So when the
app is closed in the middle, you lose less than a minute of work. The web app may lose more, if the
phone stopped it in the background first.

- A block that you stop halfway has a result, with the time and the rounds until then.
  Even a few seconds count, so whatever reads the results has to decide what is too little.
- A block that you skip before its work begins has none.
- A result that this version cannot read is kept as it is, because the app can go back to an
  older build. When the whole file cannot be read, nothing is saved over it, and the app says so
  when it starts.

What reads the results has to expect exercises that are gone, and sets of "as many as you can" in an EMOM or in
intervals, where nobody knows how many it was.

[Results.tla](../src/Workouts/Results.tla) models this. Two tabs of the web app are left out: the last one
to save wins, as with everything else.

`Today.History` still has the workout of the day, and what you finished. It also has days
from before there were results.

Results stay on the phone, like everything of your own. They cannot be downloaded
again, so a backup and an export become more important.

## How they are shown

`Workouts/EarlierResults.elm` reads them all once, when the results or the exercises change, and has the rules for your best. `Main` keeps that,
and leaves it alone while a clock runs, which saves at every round. With 600 results, two years or so, that made the start of the
app some 0.3 seconds longer (1.2 to 1.5) with the processor slowed down five times.

- **To a workout in the history** they belong by the id of the workout and the date. The history and the result both get the workout that
  the clock ran, so this holds for a remix too, also when you changed it since. Both have the day
  you started the workout, also when you train past midnight.
- **To a block** they belong by its id, without the substitutes in it.
- **Work is the same** when the format, targets, loads, notes and exercises are. Not the name, the goal or the smaller targets of a block,
  or what we correct in an exercise. When a prescription changed since, the older results stay on the page of the block, but are not your best.

## What an exercise needs

Its **zones**: the parts of the body that work, in `Exercises/Zones.elm`. The main zones are what the exercise is
for, and the lesser ones only help.

| Zone       | It counts when                          | Such as                         |
| ---------- | --------------------------------------- | ------------------------------- |
| Thighs     | Your knees bend and straighten          | Squats, lunges, box jumps       |
| Hips       | You fold at the hips and straighten     | Deadlifts, kettlebell swings    |
| Lower legs | You run or hop                          | Running, double-unders          |
| Push       | Your arms press or hold you up          | Push-ups, presses, handstands   |
| Pull       | Your arms pull, or you hang             | Pull-ups, rows, rope climbs     |
| Core       | Your trunk bends, or must stay straight | Sit-ups, back extensions, plank |

To give the same exercise the same zones every time:

- A squat or a lunge with a load also has hips as a lesser zone. A load that hangs from your hands adds pull.
- The lower back counts as core, as it bends and steadies your trunk like your abs. So a superman hold and a back extension, where your
  back bends, are for the core, and a hip extension or a Romanian deadlift, where it stays flat, for the hips.
- An exercise that is made of two has the main zones of both: a thruster has thighs and push, and so does a burpee.
- A stretch or mobility has no zones, and says so. An exercise that does not say, such as an old one of your
  own, is unknown: it neither helps nor hurts a workout.

When we know its **muscles**, those take the place of its zones, which follow from them (`Zones.zoneOf`). They are for
showing what an exercise trains: steering still goes by the zones alone. So the muscles have to give the main zones
that the rules above ask for, and may add lesser ones. The first came from another app, and where its muscles gave an exercise other main zones, or
left one out, we went by our rules. A squat there was as much for the glutes as for the quads, and a snatch only a little for the hips.

What we do **not** need:

- **Functions and modality.** They stay words in the wiki. By functions, rowing and running looked like rest, and in a
  simulation with 58 workouts a day left 11 others tied for the best next one. With zones it was one.
- **Counters for strength, stamina and agility.** Whether a block is heavy and how long it takes say enough about the first
  two, and both follow from the prescription. Few repetitions do not make strength: Cindy has sets of five. Agility cannot be
  seen in a prescription, so it would need a tag on the exercise.
- **How hard it is, seconds per repetition, or volume.** We only steer, so it is enough to know what it trains.

## How it steers the next workout

**We steer, we do not program.** What you trained is enough to suggest something else. How hard it
was is not ours to judge: that takes more questions than we want to ask, and a guess
would be wrong too often.

`Today/LastDays.elm`, `Today/Steering.elm` and `Today/WorkoutOfTheDay.elm` have the rules, in this order:

- What does not fit your filter is out, and so is a workout that you **avoid**, one with a main block that you avoid, and one with an exercise that you avoid or lack the equipment for, and that no substitute can replace. So is one that needs more than two substitutes.
- A workout **like yesterday's** waits: one that shares a main block with it, or of whose main zones at least half are the same, counted over
  those of both. Yesterday's is what Today showed you, and also what you did instead.
- Then one with a main block that you did, or that Today showed you, in the last **seven days** waits. A block with
  substitutes is still that block. When nothing else fits, the longest ago comes first.
- Of the others, it goes by the zones of the main blocks you did in the last three days, with your picks and
  substitutes. What Today showed you yesterday counts too, when you did not do it. A block that you stopped within two minutes does not count.
- A main zone counts for one and a lesser one for half, and the days for one, a half and a quarter. Each zone keeps the highest.
- The overlap of a workout is the average of that over its exercises. It is a little higher when it is as heavy
  as the last day you trained, or takes about as long: up to 10 minutes, up to 20, or more. An exercise that does
  not say its zones counts as all of them.
- A block is **heavy** when its prescription says so, not when you say so. It does not go by how a block felt.
- Among the workouts that fit your filter, it picks from the half with the least overlap. Always the least gave only 13 different workouts in 90 days, and the better half 40 or more of 58.
- From that half it picks **by chance**, with a number worked out from the date and the workout. A workout from the library or your
  own weighs 2, a composed one or one that Coach put a substitute in 1, and a favourite, the workout itself or a block, an exercise or equipment in it, makes that six times as much.
- None is hidden: "Another workout" goes through the better half first, then through the others, then through those of the last
  seven days, and at last through those like yesterday's.
- It stays the same all day, also after you did it, so it goes by the days before today only.
  It can still change when a download corrects the zones of an exercise, or when you finish yesterday's workout after midnight.
- When you did nothing in three days, and did not open the app yesterday, no zones steer it.

The weights are a first guess, tried in a simulation and not yet by an athlete. It had 120 days, the library a new install
starts with, dumbbells, a pull-up bar and a jump rope:

| Days with                                                    | Before | Now |
| ------------------------------------------------------------ | ------ | --- |
| A main block of the seven days before                        | 62     | 3   |
| The same workout as the day before, with a star, all skipped | 27     | 0   |
| A workout from the library                                   | 55     | 81  |
| Dumbbells, with a star                                       | 27     | 26  |

Before, it went through a list by date. When what you trained changed the list, it could land on the same workout again.

The weight of a workout with a substitute was tried with the library of the server, over 240 days. The numbers are days in 60 on which Coach
had put a substitute in a workout from the library, for any length and for 30 minutes:

| You have                       | Weight 2  | 1         | 0.5       |
| ------------------------------ | --------- | --------- | --------- |
| Nothing                        | 18 and 20 | 9 and 18  | 5 and 11  |
| Dumbbells                      | 35 and 36 | 25 and 30 | 22 and 21 |
| A pull-up bar and a kettlebell | 25 and 31 | 18 and 18 | 12 and 14 |
| Nearly all of it               | 0 and 0   | 0 and 0   | 0 and 0   |

With 2, they were more than half of the days for someone with dumbbells, and a workout from the library as prescribed came on 11 days in 60. With 1, that
is 22 and 13 days, and a lower weight added few: mostly more composed ones, of which many have a substitute too.

Without equipment only about 14 workouts fit as prescribed in the library of a new install, and the two rules pull against each other. A main block of the last seven days came back on 47 of 120 days,
never within three. With the seven days first, a workout like yesterday's came on 33 days, although there was another. Later, a workout could make another
more likely, such as the same strength with another load over a few weeks.

## Steps

Each fits in one session.

1. ~~Save results.~~ Done.
2. ~~Give exercises their zones.~~ Done.
3. ~~Let what you trained in the last days steer the workout of the day.~~ Done.
4. ~~Show results in the history, and your best one on a workout.~~ Done.
