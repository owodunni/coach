---
name: publish
description: Add, change, review, compare, retire, delete or import workouts, blocks, exercises and equipment in Coach's shared library on the server. Use when the user wants something in the library for everyone, asks whether what is there is right or how it compares with another source, or pastes a workout from a board to import.
---

# Publish to the library

`docs/server.md` describes the API, and `src/Wiki/Glossary.elm` the words. The server is
`https://coach.jardoole.xyz`. Everyone gets what you publish, so show the user what you
are about to publish and get their yes first.

Before you add, change or judge an exercise, read "What an exercise needs" in `docs/results.md`: it
has the rules for zones and muscles.

## The key

The network adds the key to your requests, as a network secret for
`coach.jardoole.xyz`. If you get a 401, ask for that secret. Never ask for the key in
the chat, and never write it in a file or a command.

## Steps

1. Read the library, and keep the answer in your scratch folder until you are done: it is
   how you undo a mistake. `pnpm -s run library:read > <file>`
2. Look for exercises and blocks that you can use before you make new ones. Copy the form
   of an item that is there: `src/Workouts/Json.elm` and `src/Exercises/Json.elm` are the
   full truth.
3. Show the user the workout as an athlete would read it, not as JSON, and ask.
4. Send each item by itself: a new group first, then equipment, then exercises, then blocks, then workouts. The id is in
   the address, in lower-case words with dashes. Send the whole item, without `id`, `position`,
   `createdAt` and `updatedAt`:

   ```sh
   curl -s -X PUT https://coach.jardoole.xyz/v1/workouts/heavy-only \
     -H "Content-Type: application/json" --data-binary @heavy-only.json
   ```

5. Tell the user what you added or changed. To undo a change, `PUT` what was there before.

A 422 says in `detail` what to fix. After a 409 `outdated`, read the item again and redo
your change on what is there now.

To take something out of the library, `PUT` it with `"retired": true`. Delete only a
mistake that nobody can have used yet, with a key that may: `DELETE` the same address.

## Blocks and pairings

- A workout is a list of block ids: any warm-ups first, then skill blocks and main blocks, the last of them a main
  block, and then any cool-downs. A warm-up in parts with different formats is several warm-ups.
- Make a block that others can use too. Give it a name that says what it is.
- When the source gives a goal, such as 5–7 rounds, put it in `goal`. When it says how far to scale the repetitions
  or the distance, put that in the `smallerTarget` of the set.
- `pairings` has the ids of blocks it goes well with. One side is enough. Pair a skill
  block with the blocks that need its skill, and strength with a metcon that leaves its
  muscles alone. The app composes workouts from these.
- A warm-up without pairings is a general one, and the app adds it to any workout. Put the pairings of a specific one
  on the warm-up itself: if only the other blocks name it, the app takes it for a general one. The same goes for a cool-down.
- The `style` of a block is `calisthenics` only for strength or skill with your own weight, never for a metcon, and `yoga` only for a `flow`.
- The `style` of a block is `tabata` only with 20 seconds of work and 10 of rest on one exercise or a few.

## Follow-alongs

- `seconds` is where the training ends in the video, without the goodbye after it. The block ends there.
- Put the ids of the exercises in the video in `exercises`, in the order they first come up. Watch it, or ask the user: never guess them
  from the title. Leave the field out when you do not know them all.
- Name all the equipment too, because apps from before `exercises` have only that. Give the page of the video as a source.

## Substitutes

- A substitute does a similar job as the exercise. Say in `timesAsMuch` when it takes more
  or less of it, such as two single-unders for each double-under.
- Two exercises can be substitutes for each other, such as rowing and ski. Say it on both, each
  with its own amount, and only when both ways make sense: single-unders do not become double-unders.
  Add the second exercise first without it, because each must be there before the other names it.
- Skills cannot go around: an app leaves out exercises that need each other.

## Zones

- When you know which muscles work, say so in `muscles`, and leave out `zones`: `"muscles": {"main": ["quads"], "lesser": ["glutes"]}`.
  They have to give the main zones that the rules ask for.
- Any other exercise says which `zones` work: `"zones": {"main": ["push"], "lesser": ["core"]}`. `docs/results.md`
  says what each means and has the rules. A stretch has two empty lists.
- Look at how a similar exercise has them, and show them to the user along with the rest.

## Review the library

- Judge an item by our rules, not by the other source. A difference is a question, not an error: say which rule
  ours breaks, or that there is none for it.
- Two similar exercises can have different lesser zones, because muscles may add some. That alone is no mistake.
- When a rule itself seems wrong, propose to change the rule, not the exercises one by one.
- Read the terms of a site before you download more than the page you were given. Never copy its texts or data.

## Videos and sources

- Give an exercise a `video` that shows that exercise, and not one like it. Look up its title and channel first, also for a follow-along:
  `curl -s 'https://www.youtube.com/oembed?format=json&url=https://youtu.be/<id>'`. A 401 means that it cannot play in the app.
- `PUT` replaces the whole exercise, so send the video it already has along with it.
  The same goes for the video and the sources of a block and a workout.
- Give an exercise, a block or a workout that comes from an article its `sources`, each with the title of the page and its address
  without tracking (`?_gl=…`). A workout also shows the
  sources of its blocks, so do not repeat them on it. Write the workout in our own words all the same.

## Import a board

- Ask whether the box agrees that its workout is published. If not, stop.
- Use our own words and names. Do not copy the box's text, and do not commit it.
- Never swap an exercise for a similar one. If the library lacks one, propose to add it,
  with its steps, scalings and substitutes.
- Do not bend the workout to fit the app. When something does not fit, propose to change the app, instead of leaving it out silently.
