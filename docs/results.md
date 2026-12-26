# Saving results

How we keep what you did. Saving is built, and the rest is a plan: see the [steps](#steps). The goal is to pick better workouts from what you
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
| The block, as it was       | The library changes, and you can edit or delete your own         |
| The names of its exercises | You can delete your own, and then the id says nothing            |
| Your picks and changes     | Rx or scaled, and what you really did                            |
| The score, and the splits  | Your best, and your pace                                         |

The functions and modality of its exercises are _not_ saved, but looked up by id. When we
correct an exercise, every older result is right too.

The app does not ask for the load you used, except after strength, where it is the score. So we only know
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

## What an exercise needs

Two fields, and no more:

- **Modality**: weightlifting, gymnastics or monostructural. Exactly one.
- **Functions**: any number of these. A thruster has two, and running has none.

| Function      | Such as                            |
| ------------- | ---------------------------------- |
| Squat         | Air squats, lunges, box jumps      |
| Hinge         | Deadlifts, kettlebell swings       |
| Push upwards  | Shoulder press, handstand push-ups |
| Push forwards | Push-ups, bench press              |
| Pull down     | Pull-ups, rope climbs              |
| Pull back     | Rows, ring rows                    |
| Trunk         | Sit-ups, toes-to-bar, plank        |

They cannot be worked out from the equipment: goblet squats and swings both need a
kettlebell. They have to be filled in once for the 104 exercises in the library. An exercise without them,
such as an old one of your own, is unknown: it neither helps nor hurts a workout.

What we do **not** need:

- **Muscles.** The functions say enough to avoid two days of the same.
- **How hard it is, or seconds per repetition.** We only steer, so it is enough to know what it trains.
- **Volume, or whether a load is heavy.** We do not judge how hard you trained.

## How it steers the next workout

**We steer, we do not program.** What you trained is enough to suggest something else. How hard it
was is not ours to judge: that takes more questions than we want to ask, and a guess
would be wrong too often.

- It goes by the functions and modalities of the blocks you did in the last days, and the last day
  counts the most. How long you worked says whether a block counts at all.
- It does not go by load, intensity or how a block felt.
- Among the workouts that fit your filter, those that train something else come up first. None is hidden,
  and "Another workout" still gives you the others.
- It stays the same all day, also after you did it, so it goes by the days before today only.

## Steps

Each fits in one session.

1. ~~Save results.~~ Done.
2. Give exercises a modality and functions: the types, the server's table, the editor, the
   publish skill, and all 104 exercises. Rewrite the articles of the two words in the wiki.
3. Show results in the history, and your best one on a workout.
4. Let what you trained in the last days steer the workout of the day.
