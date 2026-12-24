---
name: publish
description: Add, change, retire or import workouts, blocks and exercises in Coach's shared library on the server, or undo a publication. Use when the user wants something in the library for everyone, or pastes a workout from a board to import.
---

# Publish to the library

`docs/server.md` describes the API, and `src/Wiki/Glossary.elm` the words. The server is
`https://coach.jardoole.xyz`. Everyone gets what you publish, so show the user what you
are about to publish and get their yes first.

## The key

The network adds the key to your requests, as a network secret for
`coach.jardoole.xyz`. If you get a 401, ask for that secret. Never ask for the key in
the chat, and never write it in a file or a command.

## Steps

1. Read the library: `curl -s https://coach.jardoole.xyz/v1/library`. Look for exercises
   and blocks that you can use before you make new ones. Copy the form of an item that
   is there: `src/Workouts/Json.elm` and `src/Exercises/Json.elm` are the full truth.
2. Write the publication to a file in your scratch folder: a `description` that says
   why, and the `entries`. Put everything that belongs together in one.
   - New: `"replaces": null`. Changed: `"replaces"` is the `version` you read, and
     `content` is the whole item.
   - Retired: `"status": "retired"`, without `content`.
   - An id is lower-case words with dashes, and is in the `content` too.
3. Show the user the workout as an athlete would read it, not as JSON, and ask.
4. Send it, with a new UUID as its key. Use the same UUID if you have to try again:

   ```sh
   curl -s -X POST https://coach.jardoole.xyz/v1/publications \
     -H "Idempotency-Key: $uuid" -H "Content-Type: application/json" \
     --data-binary @publication.json
   ```

5. Tell the user the id of the publication. It undoes everything in it:

   ```sh
   curl -s -X POST https://coach.jardoole.xyz/v1/publications/$id/reversals \
     -H "Idempotency-Key: $uuid"
   ```

A 422 says in `detail` what to fix. After a 409, read the item again and redo your
change on the new version: do not only raise the number.

## Blocks and pairings

- A workout is a list of block ids: at most one warm-up, first, and a main block last.
- Make a block that others can use too. Give it a name that says what it is.
- `pairings` has the ids of blocks it goes well with. One side is enough. Pair a skill
  block with the blocks that need its skill, and strength with a metcon that leaves its
  muscles alone. The app composes workouts from these.

## Import a board

- Ask whether the box agrees that its workout is published. If not, stop: the user can
  make it as their own workout in the app.
- Use our own words and names. Do not copy the box's text, and do not commit it.
- Never swap an exercise for a similar one. If the library lacks one, propose to add it,
  with its steps, scalings and substitutes.
- Say what does not fit, such as a cool-down, instead of leaving it out silently.
