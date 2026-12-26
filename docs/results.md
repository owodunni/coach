# Saving results

A proposal. Nothing here is built yet. The goal is to pick better workouts from what you
did before, and to show you how you are doing.

**Save the facts, and work out the rest when it is needed.** Volume, duration and what you trained
all follow from what was done. If they are not saved, we can change our mind about how to
count them, and older results count too. A fact that was not saved is gone.

## What we have

- `Today.History` saves the workout of the day, and the names of the workouts you finished.
- The clock makes a `BlockResult` of every block: the attempt with your picks and changes,
  and the score. It also has the splits. All of it is lost when you leave the clock.
- A workout only counts as done when its last block ends. Stop before that, and nothing is
  saved about the blocks you did.

## What to save

A result for each block, in a file of its own beside `history`:

| What                       | Why                                                                       |
| -------------------------- | ------------------------------------------------------------------------- |
| When the block started     | Tells results apart, also when you do a workout twice in a day            |
| The date on the phone      | "Yesterday" is by your own calendar. Travelling must not move it          |
| The workout: id and name   | To show it in the history, also when it is gone                           |
| The block, as it was       | The library changes, and you can edit or delete your own                  |
| The names of its exercises | You can delete your own, and then the id says nothing                     |
| Your picks and changes     | Rx or scaled, and what you really did                                     |
| The score, and the splits  | Your best, and your pace                                                  |
| The load you used          | New. See below                                                            |
| How it felt                | New: too easy, about right or too hard. One tap, and you can leave it out |

The functions and modality of its exercises are _not_ saved, but looked up by id. When we
correct an exercise, every older result is right too.

A block takes about half a kilobyte. Two blocks a day for 300 days is less than half
a megabyte a year, and a browser keeps about five. One file will do for years.

### The load

The clock asks for a load only after strength with a load. After Fran it knows neither whether you used
43 or 30 kg, nor what "lighter" was. So ask when a block has a load, already filled
in with what you used the last time, or else with what is prescribed. A block with several loads
needs one for each exercise.

## When to save

1. When a block ends, save its result at once. Do not wait for the workout to end, or for a
   button: the app can be closed at any moment.
2. When you then type the load, the extra repetitions or how it felt, save it again in place of the first.
   The time it started says which one it replaces.
3. A block that you skip, or stop halfway, has no result, as now.

Keep a result that this version cannot read as it is, like `Library.Own` does, because the app
can go back to an older build. When the whole file cannot be read, never save over it.
The order of saving, typing and closing matters, so model it with TLA+ first.

`History` stays as it is. It also has days from before there were results.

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
kettlebell. They have to be filled in once for the 91 exercises in the library. An exercise without them,
such as an old one of your own, is unknown: it neither helps nor hurts a workout.

What we do **not** need:

- **Muscles.** The functions say enough to avoid two days of the same.
- **How hard it is, or seconds per repetition.** Your own results say it better.
- **Volume, or whether a load is heavy.** The first follows from the prescription and the score, the
  second from what you lifted.

## What it gives

For each of the last days: its functions, modalities, volume, duration and load. The workout of the day is then
the one, among those that fit your filter, that differs most from them. The last day counts the most.
It has to stay the same all day, also after you did it, so it goes by the days before today only.

Later, "too hard" several times can suggest a scaling, and an old load the next one.

## Steps

Each fits in one session. The first two do not need each other.

1. Save results: the file, the model in TLA+, and the load.
2. Give exercises a modality and functions: the types, the server's table, the editor, the
   publish skill, and all 91 exercises. Rewrite the articles of the two words in the wiki.
3. Show results in the history, and your best one on a workout.
4. Ask how it felt.
5. Pick a workout of the day that differs from the days before.
