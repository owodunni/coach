# Product

Coach gives you the experience of a CrossFit box at home, with the equipment you
have. You open it, it tells you what today's workout is, and it takes you through
it.

## Goals

1. **No planning.** Opening the app shows one workout for today. You can start
   it within two taps.
2. **It fits your situation.** The workout suits the time you have, the equipment
   you have, and whether you train with a partner.
3. **It coaches.** You learn what you are about to do before the clock starts.
   During the workout you never have to work out what comes next.
4. **It works from across the room.** You can read the clock from the floor and
   follow it by ear, with sweaty hands and a high heart rate.
5. **Your box comes along.** A workout from your box, or anywhere else, can be
   pasted in and run like any other. Not built yet.

## What a class is, and where the app stands

| In the box                          | In the app                             |
| ----------------------------------- | -------------------------------------- |
| The workout is on the whiteboard    | Workout of the day                     |
| The coach explains it               | Briefing: every exercise, with how-to  |
| The coach leads a warm-up           | In the workouts that have one          |
| The coach teaches the skills        | In some workouts, and in the exercises |
| The coach offers a lighter version  | Scalings and substitutes, to choose    |
| The clock on the wall               | Full-screen clock with beeps           |
| The coach calls out rest and rounds | Shown and beeped, not yet spoken       |
| Your score goes on the board        | A score for each block, not yet saved  |

## Screens

- **Today**, where the app starts: the workout of the day and the filters for
  time, equipment and company. The same filters give the same workout all day.
- **Workout**, the briefing: every block with its format, what that means, and its
  sets, each linking to its exercise. Choose a scaling or a substitute, and see
  whether the block is still Rx. Starts the clock.
- **Clock**, full screen, one block at a time: ten seconds to get ready, then the
  time, the rounds left (or done, in an AMRAP), the sets of this round, and work
  or rest by colour. Beeps
  through the last five seconds of every phase. You tap when a round is done if the clock cannot
  know. Ends with your score, asking only for what the clock cannot know, and goes on to
  the next block. Pause to skip a block.
- **Workouts**: every workout in the library, and the way to import.
- **Import**: a place for pasting a workout as text. It is switched off until
  something can read real boards.
- **Timer**: the same clock, set by hand, for anything else.
- **Exercises**: every exercise the app knows, with how to do it, the skills
  that prepare for it, scalings, substitutes and a link to videos.
- **Wiki**: explains the language of CrossFit that the app is built on. It opens
  with an illustrated introduction, from a whole workout down to one set. Every word
  has an article: what it means, an example, what it is made of and where it is used.
- **Settings**: which commit the web app and the Android app are from.

The wiki explains the words used here. [language.md](language.md) says where to find it
in the code.

## Who it is for

Anyone, without an account. You get the shared library, and what you save
yourself stays on your phone. Admins publish to the shared library. Reading
messy boards with a language model costs money for every import, so it is for
admins and paying users.

## Not goals, for now

- Sharing your own workouts with everyone.
- A social network, leaderboards, or class booking.
- Multi-week strength programmes.
- Counting reps with the camera or a watch.

## Open questions

- Should import understand photos of a whiteboard?
- Should everyone get the same workout of the day, as in a box, or should it take
  into account what you did this week?
