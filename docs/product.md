# Product

Coach gives you the experience of a CrossFit box at home, with the equipment you have. You open
it, it tells you what today's workout is, and it takes you through it. Boxes have more than
CrossFit on their boards, and so does Coach: Hyrox, Tabata, HIIT, flows,
calisthenics and yoga are styles you can ask for.

## Who it is for

Someone who **knows CrossFit and trains at home**. They know the words and most of the
exercises, and want a good workout without planning it. When two designs conflict, choose the
one that suits them: the way to the workout stays short, and explanations are one tap away, not
in between.

Whoever is new to CrossFit, or follows a box and trains at home in between, is welcome, but
does not decide.

Anyone can use it, without an account. You get the shared library, and what you save stays on
your phone. Admins publish to the shared library. Reading messy boards with a language model
costs money for every import, so it is for admins and paying users.

It is an app for Android, and a web app for everyone else. On the home screen of an iPhone the
web app looks like any other, and starts without a network.

## Goals

Every feature serves one of these. [features.md](features.md) says which, and how.

1. **No planning.** Opening the app shows one workout for today. You can start it within two
   taps.
2. **It fits your situation.** The workout suits the time you have, the equipment you have, and
   whether you train with a partner.
3. **It works towards your goals.** Coach picks the workout that is right for you today, from
   what you trained before, what you like, and what you want to get better at. A profile shows
   what you have trained and what is due, such as strength or your upper body. Built so far:
   a [profile](features.md#profile) with what you trained lately, [your best](features.md#your-best) on a block, favourites, what you avoid, and [steering](results.md) away from what you trained in the last days.
4. **It coaches.** You learn what you are about to do before the clock starts. During the
   workout you never have to work out what comes next.
5. **It works from across the room.** You can read the clock from the floor and follow it by
   ear, with sweaty hands and a high heart rate.
6. **Your box comes along.** A workout from your box, or anywhere else, can be pasted in and
   run like any other. Not built yet.

## Product decisions

Every change to what the athlete sees, hears or can do needs a product decision. The person you
work with makes it; you help them to make it a good one. Before you build, you must be able to
answer:

- **Who and when?** The situation the athlete is in, not "users want".
- **What goes wrong now?** The problem, not the missing button.
- **Which goal does it serve?** One of those above. If none, either the goals or the idea has
  to change.
- **What does it cost?** What gets harder, what it replaces, and which entry in the feature map
  it goes against.
- **How do we see that it works?** Something you can try in the app.

**Push back when an answer is missing or vague.**

- Look for the answer here and in the feature map first, and ask only for what is left: a few
  questions at a time, each with the answer you would choose and why.
- When you are given a solution, ask which problem it solves. Say so when something smaller
  solves it, or something we have already does.
- Words such as "better", "simpler" or "smart" are not an answer. Ask for an example.
- Say it plainly when an idea conflicts with a goal, with what we left out, or with an earlier
  decision.
- Do not build on an open question below. Get it answered first.
- Once the person has decided, build it, also when you would have chosen otherwise.

A bug fix that brings back what the feature map describes needs no decision, and neither does
work that the athlete cannot notice.

**Taking something away is a decision of its own**, also when it is a detail of a redesign that was asked for:

- Before you build, list what the athlete can do now and could not do after it, also what only takes more
  taps. Ask about each: "You can no longer check a whole group at once. Is that right?"
- Approval of a new look is not approval of what it leaves out. When you did not ask, keep it.
- Deleting a test, a message or an argument of a view because "it is not used any more" is the sign that
  something went. Moving a test to another page counts too.
- Writing it in the feature map does not make it decided. Say it first in the pull request, under "No longer possible".

**Write the decision down in the same change**: the goals and what we left out here, the
reasons in the feature map, and what is still to build in [todo.md](todo.md).

## Screens

Today, Workouts, Timer and Exercises are the tabs. The others open from inside a screen. On a
phone the clock has no tabs. On a tablet the tabs are in a rail at the left, and what you open
from a screen comes in a side panel beside it. The [feature map](features.md) says what each
does and why.

- **Today**, where the app starts: the workout of the day with its briefing, highlighted once you did it, and the
  history below it, with what you did today and how it went.
- **Introduction**, in place of Today on your first launch: what Coach is, and three short questions about your time, your equipment, and the exercises you love or avoid.
- **Workout**: the same briefing for any other workout: every block before you start, with your best when you did it before, and your
  changes to it.
- **Clock**, full screen, one block at a time, and your score at the end. In a follow-along, its video
  takes the place of the clock, and a workout with a video of its own has the clock above it. On other screens it is a bar above the tabs.
- **Workouts**: all of them with your remixes, to search and filter, with your favourites and what you avoid. Leads to the blocks.
- **Blocks**: what workouts are made of, each with its pairings and your results, to add to today's workout, star or avoid.
- **Filters**, a sheet over Today and Workouts: your time, equipment, favourites, company and styles, and what comes besides the main blocks.
- **Timer**: the clock, set by hand.
- **Exercises**: every exercise, to search and filter, with your favourites and what you avoid, and the words of the wiki when you
  ask for them. The language of CrossFit is always there, to learn more.
- **Exercise**: how to do it, a star to make it a favourite and an icon to avoid it, the muscles or zones it trains, what prepares for it, and what can take its
  place.
- **Wiki**: an illustrated introduction, and an article for every word.
- **Profile**: your body with what you trained in the last seven days, your equipment, your favourite exercises and those you avoid.
  Opens from the icon of a person on every other screen but the settings and the clock.
- **Settings**: light or dark, a theme, and which builds are running. Opens from the gear on the profile.

The wiki explains the words used here. [language.md](language.md) says where to find it in the
code.

## Not goals, for now

- A full editor for a workout, or building one from nothing. You swap or scale its exercises, and add or
  remove whole blocks.
- Sharing your own workouts with everyone.
- A social network, leaderboards, or class booking.
- Multi-week strength programmes.
- Counting reps with the camera or a watch.

## Open questions

- **How does Coach work towards a goal?** You choose it, such as getting stronger, and Coach makes one good
  choice a day, not a plan for the weeks ahead. Which goals there are, and what suits each, is still
  [open](features.md#your-own-goal).
- **What does the profile count?** Exercises have zones, and a block is heavy or not. Steering
  needs [no more](results.md#what-an-exercise-needs), but a profile of strength, stamina or
  agility might. Agility cannot be seen in a prescription.
- **Does Coach also learn what you like** from what you do and skip? Now you tell it, with
  [favourites and what you avoid](features.md#favourites-and-what-you-avoid).
- Should import understand photos of a whiteboard?
