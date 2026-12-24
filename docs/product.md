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

## Screens

Today, Workouts, Timer and Exercises are the tabs. The others open from inside a screen.

- **Today**, where the app starts: the workout of the day. The same filter gives the
  same workout all day, and a button gives another that fits.
- **Workout**, the briefing: every block with its format, what that means, and its
  sets, each linking to its exercise. Choose a scaling or a substitute, and see
  whether the block is still Rx. Starts the clock.
- **Clock**, full screen, one block at a time: ten seconds to get ready, then the
  time, the rounds left (or done, in an AMRAP), the sets of this round, and work
  or rest by colour. Beeps
  through the last five seconds of every phase. You tap when a round is done if the clock cannot
  know. Ends with your score, asking only for what the clock cannot know, and goes on to
  the next block. Pause to skip a block.
- **Workouts**: every workout in the library, or those that fit your filter. Search
  them by name, format or exercise, or let the app pick one of those shown. The button
  at the bottom leads to importing.
- **Filters**, a sheet that a floating button opens on Today and on Workouts: the time
  you have, your equipment and your company. Both screens share one filter. Until you
  set it, Workouts shows everything, and Today what needs no equipment and no partner.
- **Import**: a place for pasting a workout as text. It is switched off until
  something can read real boards.
- **Timer**: the same clock, set by hand, for anything else.
- **Exercises**: every exercise the app knows, with how to do it, the skills
  that prepare for it, scalings, substitutes and a link to videos.
- **Wiki**: explains the language of CrossFit that the app is built on. It opens
  with an illustrated introduction, from a whole workout down to one set. Every word
  has an article: what it means, an example, what it is made of and where it is used.
  Opens from the book on Today, and its articles from the linked words on any screen.
  Every article leads to the introduction.
- **Settings**: which commit the web app and the Android app are from. Opens from
  the gear in the corner of every screen.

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
