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

Today, Workouts, Timer and Library are the tabs. The others open from inside a screen.
On a phone the clock has no tabs.

On a tablet the tabs are in a rail at the left, with the settings below them. What you open from a screen
comes in a side panel, and the screen stays as it was. So do the sheets: you see the workouts change while
you filter. Going back leads through what you opened, and the cross closes it all. The tabs, the editors
and the clock take the place of the screen. The button of the filters or the settings is highlighted while
their panel is open, and closes it when you press it again.

- **Today**, where the app starts: the workout of the day with its briefing, so that you can start it right
  there. It goes for something else than you trained in the last three days ([results.md](results.md)). The same filter gives the
  same workout all day, and a button on its card gives another that fits. Its name leads to its own page. Below it is the history: the workout of each day before, by date, with those you did
  highlighted. The filter does not change it. A day on which you did not open the app is not there.
- **Workout**: the same briefing, for any other workout.
- **Briefing**, on both: the card says whether you do the workout Rx, and opens a sheet to choose a scaling or
  a substitute. With several blocks, it counts those you scaled. Every block has its name, time, kind and format,
  says what the format means, and leads to its own page. The
  sets of every block link to its exercise, where you can choose a change too. An exercise that you
  changed says what it is done instead of, and has an icon to change it back; so does the
  page of the exercise that took its place. A rep scheme is written once, as 21-15-9. The
  bottom of the screen starts the workout.
- **Clock**, full screen but for the rail of a tablet, one block at a time: ten seconds to get ready, then the
  time, the round, its sets, and work or rest by colour, under the name of the workout and a
  bar that fills as the block's time passes. For time counts up, with the cap below, and goes on
  during a rest. At your own pace counts every round from zero, with the total and the cap below. Beeps through the
  last three seconds of every phase, and the last five of getting ready.
  You tap when a round is done if the clock cannot
  know. Ends with your score, asking only for what the clock cannot know, and goes on to
  the next block. Pause to skip a block. What you did is saved on your phone, also of a block that you
  stop halfway. It goes on while you look around in the app, in a
  bar above the tabs with the sets of this round, until you stop it. The screen stays on while it runs. In the
  Android app, a notification shows it in another app or with the phone locked, with a button
  to pause. Your music gets quieter for the beeps, and pauses with the clock. The web app
  is silent while you are in another app, and shows the right time when you come back.
- **Workouts**: every workout in the library and your own, or those that fit your filter.
  Search them by name, format or exercise, or let the app pick one of those shown. Make
  one by putting blocks together: the app suggests what goes well with those you have, or
  composes one that fits your filter, with a substitute in a metcon now and then.
- **Blocks**: warm-ups, skill blocks, strength, metcons and cool-downs to make workouts from. Each
  has its pairings, the blocks it goes well with. A block can have a goal, a video and sources, and a
  workout the last two. Opens from Workouts.
- **Filters**, a sheet that the button at the top left of Today and Workouts (top right on a tablet) opens: the time
  you have, your equipment and your company. Star your favourite equipment, and it comes up more often.
  Both screens share one filter, and it is still there the next day. Until you
  set it, Workouts shows everything, and Today what needs no equipment and no partner.
- **Timer**: the same clock, set by hand, for anything else.
- **Library**: every exercise and every word of the wiki in one list, with a search. You
  can show only the exercises or only the words. Leads to the wiki's introduction.
- **Exercise**: how to do it, its equipment, the zones it trains, a video or else a link to look for one, the skills that prepare
  for it, scalings, substitutes, the workouts that use it and its sources.
- **Making your own**: every workout, block and exercise has a pencil in the corner to
  change it. What is in the library stays as it is: you change a copy. The bin in the corner
  of the editor deletes your own.
- **Wiki**: explains the language of CrossFit that the app is built on. It opens
  with an illustrated introduction, from a whole workout down to one set. Every word
  has an article: what it means, an example, what it is made of and where it is used.
  Opens from the library, and its articles from the linked words on any screen.
  Every article leads to the introduction.
- **Settings**: light, dark or as the phone has it, and a theme, both remembered on the
  phone. Below that, which commit the web app and the Android app are from. Opens from
  the gear in the corner of every screen but the clock, or in the rail of a tablet. The clock's colours for work
  and rest are the same in every theme.

[features.md](features.md) says why each feature is there, and what it does on purpose.
The wiki explains the words used here. [language.md](language.md) says where to find it
in the code.

## Who it is for

Anyone, without an account. You get the shared library, and what you save
yourself stays on your phone. Admins publish to the shared library. Reading
messy boards with a language model costs money for every import, so it is for
admins and paying users.

It is an app for Android, and a web app for everyone else. On the home screen of an iPhone
the web app looks like any other, and starts without a network.

## Not goals, for now

- Sharing your own workouts with everyone.
- A social network, leaderboards, or class booking.
- Multi-week strength programmes.
- Counting reps with the camera or a watch.

## Open questions

- Should import understand photos of a whiteboard?
