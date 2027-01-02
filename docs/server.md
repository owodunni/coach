# Server

One Cloudflare Worker, `coach`, described in `cloudflare.config.ts`. It serves the
web app at `coach.jardoole.xyz`, and the [library](#the-library) under `/v1`. The code
is in `server/`, with [Hono](https://hono.dev), [Zod](https://zod.dev) and
[Drizzle](https://orm.drizzle.team).

| File                           | Does                                                                                            |
| ------------------------------ | ----------------------------------------------------------------------------------------------- |
| `server/schema.ts`             | The tables. Drizzle writes the [migrations](#change-a-table)                                    |
| `server/library/routes.ts`     | Addresses, and what a request must look like                                                    |
| `server/library/logic.ts`      | The rules. Knows nothing of HTTP or SQL                                                         |
| `server/library/repository.ts` | The queries                                                                                     |
| `server/keys.ts`               | What a key may do                                                                               |
| `server/deploy/`               | Deploys, copies the library to the previews and names them, and signs the web build for the app |

Each layer of the library asks only the one below. `cf` writes its own files to
`.cloudflare/`, and nothing of ours is there.

## Deploys

Cloudflare builds every push itself, through its connection to GitHub.

| Push to     | Command                   | Address                        |
| ----------- | ------------------------- | ------------------------------ |
| main        | `pnpm run deploy`         | `coach.jardoole.xyz`           |
| `fix-timer` | `pnpm run deploy:preview` | `fix-timer.coach.jardoole.xyz` |

Both first bring the database [up to date](#change-a-table) (`server/deploy/deploy.ts`).
A preview also copies the library of `coach.jardoole.xyz` into its own. What you only added
there stays.

Each address also has two files for the app:

- `build.json` describes the build: its commit, its time, and what it needs.
- `bundle.signed` is the whole web app: a signature on the first line, then a zip of
  every file.

GitHub builds the APKs (`.github/workflows/android.yml`): for main when the native or the
web code changed, and for a pull request only when the native code did. A new install
has to start with the newest screens, because the
[introduction](features.md#introduction-on-first-launch) comes only on the first launch.

## Updates

The APK comes with a copy of the web app, so it always starts, also without a network.

1. At every start, and when you come back to it, the app looks for a newer build of
   main, and downloads its `bundle.signed` in the background.
2. Rust checks its signature and saves it (`src-tauri/src/builds.rs`).
3. The app offers to restart, but not while a clock is running,
   because a restart would lose them.
4. The restart, or else the next start, shows it. A restart comes back to the screen you
   were on. If the build does not get going, the start after that goes back to the one
   before. It may only have been closed too early, so the app downloads it again for one
   more try, unless there is a newer one.

[Updates.tla](../src/Builds/Updates.tla) is a small model of these rules, checked in every
order that its steps can happen. It is not the code: change them together.

A new APK is only needed when `src-tauri/` changed. The app then says so, with a link to
download it. Until you install it, you keep the newest web app that your APK can run:
one that uses newer Rust commands (`NATIVE_API_VERSION`) is not installed. A preview
that needs a newer APK links to its own, or to the one of main when it has none.

A pull request that changes the native code gets a debug APK, "coach debug", which
installs beside Coach. It asks
before it updates, so that a push does not change what you are in the middle of
testing. Every pull request gets a link that opens its preview in any Coach,
until you leave it. The settings say which preview is running, link to its pull request,
list the ones you opened before, to switch between them, and let you try the look of iOS
or Android on any device. A release never reads that choice.

### In a browser

The web app also starts without a network. A service worker (`src/Builds/offline/worker.ts`)
downloads a build, checks each file against the hash that `server/deploy/offline-worker.ts`
wrote into it, and starts the app from them. It looks for a newer build at every start,
and when you come back to it, and offers to restart, as the Android app does. Otherwise
it shows the newer build once Coach was closed in every tab: reloading is not enough.
Other open tabs keep the build they have loaded.
[Offline.tla](../src/Builds/offline/Offline.tla) models this.

### Signing keys

Main signs with one key and previews with another, because a branch can read the
secrets of its own build. What the preview key signs is never installed in Coach.
The public keys are `src-tauri/releases.pub` and `src-tauri/previews.pub`. The private
ones are build secrets in Cloudflare, `TAURI_SIGNING_PRIVATE_KEY` and
`TAURI_SIGNING_PRIVATE_KEY_PASSWORD`. Keep a backup: with a new key, everyone has to
install a new APK by hand.

The dashboard cannot give production and previews different values.
`pnpm exec cf builds workers edit` can, with
`--production-settings-environment-variables` and
`--previews-base-config-environment-variables`.

## The library

The equipment and its groups, exercises, blocks and workouts that everyone gets are in D1, Cloudflare's SQLite.
Anyone can read them. Changing them needs a key, and is mostly done by Claude Code, with
the skill in `.claude/skills/publish/`.

There is a table for each: `groups`, `equipment`, `exercises`, `blocks` and `workouts`. A row is one of them, with
its fields as columns under our own words. Equipment names its group by its id, an exercise its equipment, a block its exercises, and a
workout its blocks. The server sends a row as it is. `pnpm -s run library:read` prints all of them.

| Request                 | Key          | Does                                                   |
| ----------------------- | ------------ | ------------------------------------------------------ |
| `GET /v1/changes`       |              | What [changed](#only-what-changed). What the app reads |
| `GET /v1/library`       |              | Everything, for apps from before `/v1/changes`         |
| `GET /v1/workouts`      |              | All of one table. The same for the other four          |
| `GET /v1/workouts/{id}` |              | One item                                               |
| `PUT /v1/workouts/{id}` | any          | Adds it (201), or replaces the whole of it (200)       |
| `DELETE` the same       | `may_delete` | Deletes it (204), unless something else uses it (409)  |

```http
PUT /v1/workouts/heavy-only
Authorization: Bearer coach_…
Content-Type: application/json

{ "name": "Heavy only", "blocks": ["hinge-practice", "heavy-deadlifts"] }
```

- **One at a time, in order:** a new group, then equipment in it, then an exercise that needs it, then a block with that, then a workout with
  the block. To delete, go the other way.
- **Substitutes** are ids of other exercises. When one takes more or less of it, say so in
  `timesAsMuch`: `"substitutes": ["single-under"], "timesAsMuch": { "single-under": 2 }`.
- **Zones** say which parts of the body an exercise is for, and which only help:
  `"zones": { "main": ["push"], "lesser": ["core"] }`. A stretch has two empty lists. The
  others are `thighs`, `hips`, `lowerLegs` and `pull`.
- **Muscles** take the place of the zones when you know them, in the same form:
  `"muscles": { "main": ["quads"], "lesser": ["glutes"] }`. The zones follow from them, so an exercise has one of the two.
  `server/schema.ts` lists them. A new zone or muscle needs a new version of the app first. Apps from before
  there were muscles take such an exercise for one that does not say its zones, until they have updated.
- **A video** is the `id` that YouTube gives it: the 11 characters after `v=` in its address, as in
  `"video": "MiwAOXgZ8Qs"`. Leave it out when there is none. Exercises, blocks and workouts can have one.
- **Sources** say where an exercise, a block or a workout comes from:
  `"sources": [{ "title": "The CrossFit Warm-Up", "address": "https://…" }]`. Only addresses that start with `https://`.
- **A block** can have a `goal` in words: `"goal": "5–7 rounds"`. A set can have a `smallerTarget`, in the form of its
  `target`, for whom the target is too much.
- **A block has a style**: `crossFit`, `hyrox`, `tabata`, `hiit`, `flow`, `calisthenics` or `yoga`. Without one it is `crossFit`. A block of the kind
  `flow` has the style `flow` or `yoga`, and no other has. Apps from before those last two styles leave out what has them, until they have updated.
- **A follow-along** has a format with the `video`, the `seconds` and the `equipment` it needs, and one round without sets:
  `"format": { "type": "followAlong", "video": "LxzLP2GQjNQ", "seconds": 1866, "equipment": ["macebell"] }, "rounds": [[]]`.
  Beside the `equipment` it can have `exercises`, the ids of those in the video: `"exercises": ["macebell-360", "macebell-mill"]`. Without them,
  [steering](results.md#how-it-steers-the-next-workout) cannot go by what it trains. Apps from before this do not read them, and still play the video.
  Apps from before there were styles leave out a flow and a follow-along, and every workout with one, until they have updated.
- **Holds that end by themselves**: with `"clockEndsTimedRounds": true` in the format `roundsWithRest`, the clock ends every round that is one set with a target in `seconds`.
  In apps from before this, the athlete ends them.
- **Rest between rounds** is `restSeconds` in the format `roundsWithRest`, which the app calls "at your own pace". It is
  always there, and can be 0. When the rest differs, `rests` goes before it, has the seconds after each round, and starts
  over: `"restSeconds": 0, "rests": [0, 0, 120]`. The format `forTime` has only `rests`, and there is no rest without it.
- **An AMRAP with rest** has the format `amrapWithRest`: `"format": { "type": "amrapWithRest", "times": 5, "workSeconds": 120, "restSeconds": 60 }`,
  with at least 2 `times`. Apps from before this leave out a block with it, and every workout with one, until they have updated.
- **Apps from before cool-downs** leave out a block with a rest of 0 or of the kind `coolDown`, and every workout
  with one, until they have updated.
- **To stop offering an item**, `PUT` it with `"retired": true`. It is still there for
  whatever uses it. Prefer this to deleting: the server cannot see who has the item in a
  workout of their own, and without it that workout is gone from their screen.
- **Groups** have only a `name`. The filter shows those with equipment, in the order they were added in. Apps from before
  there were groups know only `freeWeights`, `barsAndRings`, `machines` and `oddObjects`, and leave out equipment in any
  other, with what needs it. So put nothing in another until everyone has updated.
- **Equipment** has a `name` and a `group`, the id of one. The filter lists it at once, also before an exercise needs it. When it is
  retired, nobody can choose it any more, so retire what needs it too.
- **The Worker reads a new item with the app's own Elm code** (`src/Library/Check.elm`)
  before it writes, and refuses a change that the app could not read or run. It checks only what is
  around the item: what that needs, and the workouts with a changed block. The table `uses` says which items name
  which. A test compares this with a check of the whole library.
- **Of two changes at the same moment**, one gets a 409: send it again. Each was checked
  against a library without the other, and together they could break it.
  `server/library/Library.tla` shows how.
- **Errors** are `application/problem+json` ([RFC 9457](https://www.rfc-editor.org/rfc/rfc9457)).
  Go by the `type`, and read the `detail`.

### Only what changed

Nothing that the app asks, and no change, should take the Worker longer because the library grew. So the app has a number, and asks
what came after it:

```http
GET /v1/changes?series=91c2d8a4f0b7e635&since=4711

{ "series": "91c2d8a4f0b7e635", "since": 4711, "next": 4713, "more": false, "changes": [
  { "collection": "blocks", "id": "cindy", "item": { … } },
  { "collection": "exercises", "id": "hops", "item": null }
] }
```

- **An item that is null** was deleted.
- **With `more`**, ask again from `next`. The app uses what it read only after the last page, because until then a
  block can lack its exercise.
- **`since` is 0** when the answer starts from nothing. That is so for a new app, and for one whose numbers are of
  another `series` or too high. Forget what you had.
- **Triggers in the database give the numbers**, so a migration that changes rows needs to do nothing. One that makes a table
  again, as Drizzle does for some changes, loses its triggers and has to make them again. A test fails without them.
- **A new column does not count as a change.** When phones need its default, start a new series in the
  migration: `UPDATE revision SET series = lower(hex(randomblob(8)))`.

- **A new column that names other items** needs new triggers for `uses`: drop the `…_added` and `…_changed` of its table in a migration, and
  make them again. Without that, the server lets you delete what the column names.

[Sync.tla](../src/Library/Sync.tla) models this. `src/Library/changes.ts` is the side of the app.

### When a key leaks

Whoever has a key can add and change anything, and with one that may delete, delete it too.
Give what does not need to delete a key that cannot. Take the key away:

```sql
DELETE FROM api_keys WHERE name = 'claude-code'
```

Then put the database back with [D1's Time
Travel](https://developers.cloudflare.com/d1/reference/time-travel/), which keeps every
minute of the last 7 days on the free plan. Take the key away again after that, because it
comes back too. The database has only the hash of a key.

Going back also takes back the numbers of the changes, which are then given again to others. Always start a new series after it,
so that every phone downloads the library again:

```sql
UPDATE revision SET series = lower(hex(randomblob(8)))
```

### Set it up

There are two databases, `coach-library` for main and `coach-library-previews` for every
preview, so that the code of a branch never touches the real one. The first preview makes its
own. Make the other, which the next deploy of main finds by its name and fills:

```sh
pnpm exec cf d1 create --name coach-library
```

Then make a key. This
lets the server accept it, and prints it once:

```sh
pnpm run key:new claude-code             # can add and change
pnpm run key:new owner --may-delete      # can delete too
pnpm run key:new claude-code --previews  # for the library of the previews
```

Give the key to Claude Code as a network secret for the host, never in a chat.

Without its database, a deploy of main fails, and what was there stays. `pnpm run dev`
starts without one: `/v1/changes` fails and the app keeps the library it has.

### Change a table

1. Change `server/schema.ts`.
2. `pnpm run migration:new --name <what-it-adds>` writes the SQL to `server/migrations/`.
   For what Drizzle cannot write, such as new rows, add `--custom` and write it yourself.
3. Push. The deploy applies the migration just before the code that needs it: a push to
   a branch in the database that all previews share, and main in the real one.

The checks fail when the schema has something that no migration makes. Read the SQL before
you push it: Cloudflare does not wait for the checks, and a migration can drop a column.

A migration is applied once, so never change one that you pushed: add another. The old
code runs until the deploy is done, so it has to work with the new tables: give a new
column a default, or let it be empty. Fill it in a second push, once the first is live: until then the old code sends the
rows without it, and a phone does not ask for them again.

### On the phone

The app works without the server. It starts with the library that is compiled in
(`Workouts/Library.elm`, `Exercises/Library.elm`, `Exercises/EquipmentLibrary.elm`), downloads what changed at every start
and when you come back to it, and saves that. An item that this version of the app
cannot read is left out, with what is made of it. An APK built on a computer keeps the
library of its own code.

Rust saves eight files (`src-tauri/src/saved.rs`), and a browser uses its local storage:

- `library`: the library as it was after the last download, which server it came from, and the series and number of its last
  change.
- `own`: your remixes, and the workouts, blocks and exercises you made with an older app. They never leave the phone, so nobody
  else's content needs moderating. Android backs up the app's files, up to 25 MB. An
  item that the app cannot read is kept as it is, for a version that can.
- `choices`: which workouts today's is picked from. They are chosen once a day, so that
  a download does not change the workout of the day.
- `history`: the workout of the day on each day, and which workouts you did, with their names.
  Like your own, it is not saved over when it cannot be read.
- `results`: what you did, a result for each block ([results.md](results.md)).
- `filter`: the filter, with the equipment you have, and your favourites. They are yours, so the
  server never sees them.
- `preferences`: your favourite exercises, and those you avoid. An older app would drop them from `filter`, so they
  have a file of their own.
- `explained`: which explanations of a star you have seen.

Your own ids start with `own-`, and the server refuses those.

### Limits

Checked in December 2026. The free plan allows 100,000 requests a day, and 10 ms of CPU
for each. Waiting for the database does not count. With 925 items, on a computer, a page of 200 changes takes
about 3 ms, a `PUT` 4 ms, and the answer that nothing changed far less than 1 ms. None of these grow with the library.
`GET /v1/library` and the lists of one table do, but the app no longer asks for them. Take the first away once nobody has an
app that does.

Workouts from a box are published to everyone. Ask the box first, and write them in our
own words.
