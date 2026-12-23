# Language

The words we use for training, and what each one means here. Use them the same
way in conversation, on the screen, in the docs and in the code. If a word is
missing or does not fit, change this page first and the code with it.

[language-map.html](language-map.html) draws how the words fit together. Open it in
a browser. When this page changes, change the map too.

The app's wiki explains the same words. It is built from the types in the code, so
it does not compile when a type and its article disagree, and a test fails when it
does not have the same words as this page.

```
Workout
└─ Block, one or more in order: warm-up, skill, strength or metcon
   └─ Prescription
      ├─ Format: how the block is timed, and who ends a round
      └─ Round, one or more
         ├─ Set, one or more
         │  ├─ Target
         │  ├─ Load, if any
         │  └─ Exercise
         │     ├─ Equipment it needs
         │     ├─ Skills that prepare for it
         │     ├─ Scalings that make it easier
         │     └─ Substitutes for when the equipment is missing
         └─ Rest, if any
```

## The plan

- **Workout**: all the training you do in one go: a name, its blocks in order, and
  whether it is for one person or for partners.
- **Block**: a piece of a workout with its own prescription. It is almost a
  workout of its own, but it has no name, only a kind. Blocks do not hold blocks.
- **Kind**: what a block is for:
  - **Warm-up**: gets you warm. A workout has at most one, and it comes first. It
    counts towards the time you have.
  - **Skill block**: practises skills for an exercise that comes later in the
    workout. It leads up to a main block, and a main block can have several.
  - **Main block**: what the workout is about. A workout has at least one.
    - **Strength**: few repetitions, heavy or hard, with time to recover.
    - **Metcon**: metabolic conditioning. Work that keeps your heart rate high.
- **Prescription**: all that a block asks for, as written on the board: its
  format and its rounds. It is the plan, and does not change when someone trains.
- **Round**: one pass through a block's sets, rest included. Rounds can differ, and
  start over when the format has more of them than are written down.
- **Set**: one go at one exercise, with a target and often a load. It has no
  length in time, unless time is its target.
- **Target**: how much to do in a set: repetitions, a distance, calories, a time,
  or as many as you can.
- **Load**: the weight in a set. 43/30 kg means 43 for men and 30 for women.
  **Heavy** leaves the weight to the athlete.
- **Note**: what else to know about a set, such as "slow" or "shared".
- **Rep scheme**: the targets of rounds that differ only in repetitions, as in
  21-15-9.
- **Chipper**: a long list of sets that you go through once. It has one round.
- **Company**: who the workout is for, one person or partners.

A box often writes only the strength and the metcon on the board, and leaves the
warm-up and the skills to the coach. Such a workout is still complete here.

## The exercise

- **Exercise**: something the app can explain, such as a thruster.
- **Equipment**: what an exercise needs. A workout needs all the equipment of all
  its blocks.
- **Skill**: a small exercise that prepares for a bigger one, as single-unders do
  for double-unders. It is an exercise like any other; being a skill is what it
  is _to the bigger one_. Where you practise it is a **skill block**. Only as the
  heading of such a block, beside Strength and Metcon, may "Skill" stand alone.
- **Scaling**: a way to make an exercise easier for the athlete, such as push-ups
  on your knees or a lighter load. You scale because of your **level**.
- **Substitute**: another exercise that does a similar job with other equipment,
  or none. You substitute because of your **equipment**.
- **Level**: how far the athlete has come with an exercise. The app does not know
  it yet. Never call it "skill level", since a skill is something else.

## What you did

- **Attempt**: a block as one athlete does it: the prescription, with that
  athlete's changes.
- **Change**: a scaling or a substitute that the athlete chose.
- **Rx**: done exactly as prescribed. It is said of a block, not of a workout: you
  can do the strength Rx and scale the metcon.
- **Scaled**: done with any change, whether for level or for equipment. The
  attempt remembers which.
- **Rating**: whether an attempt is Rx or scaled.
- **Score**: how a block went. What it is depends on the kind and the format:

  | Block                  | Score                                 |
  | ---------------------- | ------------------------------------- |
  | Warm-up or skill block | Completed                             |
  | Strength with a load   | The heaviest load                     |
  | For time               | The time, or how far the cap let you  |
  | AMRAP                  | Rounds, and extra repetitions         |
  | Rounds with rest       | Completed, or how far the cap let you |
  | EMOM, intervals        | Completed                             |

- **Measure**: which of these a block is scored by. A strength block for which the
  athlete gives no load is scored by its format instead.
- **Result**: an attempt and its score. A workout's result is the results of its
  blocks. A skipped block has none.

## Time

- **Format**: how a block is timed. It decides who ends a round.
  - The athlete does:
    - **For time**: finish the rounds as fast as you can, under a cap.
    - **AMRAP**: as many rounds as possible in a set time.
    - **Rounds with rest**: do each round at your own pace, then rest for a set
      time, under a cap.
  - The clock does:
    - **EMOM**: a new round starts every minute, or at another fixed time such as
      every two minutes. What is left of the round is rest,
      but the clock shows work throughout: it cannot know when you are done.
    - **Intervals**: work and rest in turn, both of a set length. Tabata is eight
      times 20 seconds of work and 10 of rest.
- **Rest**: time to recover. It is part of the round it follows, but
  the last round has none. For now the format sets it, the same for every round.
- **Cap**, or time cap in full: the longest a block may take when the athlete ends the rounds.
- **Split**: how long the athlete worked on one round, without its rest.
- **Clock**: what runs one block and shows it. After a block it offers the next.
- **Timer**: a clock you set by hand, with a format but no workout.
- **Phase**: what the clock wants from you now: **get ready**, **work** or
  **rest**.
- **Timeline**: a whole format laid out in time. Each of its **segments** is a
  stretch spent in one phase of one round.
- **Cue**: a sound that says a phase is about to end, or that another has begun.

## Around the workout

- **Athlete**: whoever is training.
- **Box**: a CrossFit gym. Its workouts are on the **board**.
- **Library**: the workouts and exercises the app comes with.
- **Filter**: what a workout must fit to be picked: your time, equipment and
  company.
- **Workout of the day**: the one workout the app picks for today, among those
  that pass the filter.
- **Briefing**: the screen that explains a workout before the clock starts, and
  where you choose your changes.
- **Wiki**: these words, explained to athletes in the app. Every word has an
  **article**, which says what it is made of and where it is used.

## Words to avoid

| Instead of                    | Say                | Because                               |
| ----------------------------- | ------------------ | ------------------------------------- |
| Part, section, piece          | Block              | One word is enough                    |
| Block, for a piece of a clock | Phase, segment     | A block belongs to a workout          |
| Movement                      | Exercise, set      | A set is an exercise with a target    |
| Dose                          | Target, load       | They are two things                   |
| Scheme                        | Format             | A rep scheme is something else        |
| Set, for all the exercises    | Round              | A set is one exercise                 |
| Modified                      | Scaled             | The change itself says why            |
| Performance log               | Result             | Plainer                               |
| Skill level                   | Level              | A skill is a small exercise           |
| Scaling, for lack of kit      | Substitute         | It depends on equipment, not on level |
| WOD                           | Workout of the day | Spell it out                          |

## Left out

- **Cool-down** and **accessory** work are not kinds of blocks. Real boards have
  them, so importing may bring them back.
- **Session** and **track**, for a gym with several classes or versions of a day.
- **Tie-break**, for competitions.

A round can also have rest between its sets. The app cannot do that yet.
