# Server

One Cloudflare Worker, `coach`, described in `cloudflare.config.ts`. It serves the
web app at `coach.jardoole.xyz`, and the [library](#the-library) under `/v1`. The code
is in `server/`, with [Hono](https://hono.dev), [Zod](https://zod.dev) and
[Drizzle](https://orm.drizzle.team). Like the app, it has a folder for each feature:

| Folder                 | About                                                      |
| ---------------------- | ---------------------------------------------------------- |
| `server/library/`      | The exercises, blocks and workouts, and whether they work  |
| `server/publications/` | The ledger: publishing, reversing, and what one key may do |
| `server/keys/`         | Who may publish                                            |

In a folder, each layer is a file that asks only the one below:

| File            | Does                                                           |
| --------------- | -------------------------------------------------------------- |
| `routes.ts`     | Addresses and headers. `requests.ts` says what a request holds |
| `logic.ts`      | The rules. Knows nothing of HTTP or SQL                        |
| `repository.ts` | The queries                                                    |

`keys/` has no routes of its own: `authenticate.ts` guards those of the others. `api.ts`
and `services.ts` put the features together. `schema.ts` describes the tables, which
refer to each other, and Drizzle writes the [migrations](#change-a-table) from it.

The web app downloads the library with Hono's client, which gets the address from the
type of the routes. What comes back is read by Elm, which cannot use TypeScript's types.

## Deploys

Cloudflare builds every push itself, through its connection to GitHub.

| Push to     | Command                   | Address                        |
| ----------- | ------------------------- | ------------------------------ |
| main        | `pnpm run deploy`         | `coach.jardoole.xyz`           |
| `fix-timer` | `pnpm run deploy:preview` | `fix-timer.coach.jardoole.xyz` |

Both first bring the database [up to date](#change-a-table) (`.cloudflare/deploy.ts`).

Each address also has two files for the app:

- `build.json` describes the build: its commit, its time, and what it needs.
- `bundle.signed` is the whole web app: a signature on the first line, then a zip of
  every file.

GitHub builds the APKs (`.github/workflows/android.yml`), only when the native code
changed. A new install may therefore start with older screens, and shows the newest at
its second start.

## Updates

The APK comes with a copy of the web app, so it always starts, also without a network.

1. In the background, the app downloads the newest `bundle.signed` of main.
2. Rust checks its signature and saves it (`src-tauri/src/builds.rs`).
3. The next start shows it. If it does not get going, the start after that goes back
   to the one before. It may only have been closed too early, so the app downloads it
   again for one more try, unless there is a newer one.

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
and list the ones you opened before, to switch between them.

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

The exercises, blocks and workouts that everyone gets are in D1, Cloudflare's SQLite.
Anyone can read them. Publishing needs a key, and is mostly done by Claude Code, with
the skill in `.claude/skills/publish/`.

### A ledger

It works like a bank's books: you never edit a balance, you post a transaction. The
only way to change the library is to add a **publication**. It adds a new version of
each item it is about, and the old versions stay. A mistake is undone by a
**reversal**, which is a publication too.

| Request                                | Key | Does                                                  |
| -------------------------------------- | --- | ----------------------------------------------------- |
| `GET /v1/library`                      |     | Everything, in its newest version. What the app reads |
| `GET /v1/workouts`                     |     | One collection. Also `exercises` and `blocks`         |
| `GET /v1/workouts/{id}`                |     | The newest version of one item                        |
| `GET /v1/workouts/{id}/versions`       | yes | Every version, newest first                           |
| `GET /v1/publications`                 | yes | The ledger, 20 at a time, newest first                |
| `POST /v1/publications`                | yes | Publishes                                             |
| `GET /v1/publications/{id}`            | yes | One publication                                       |
| `POST /v1/publications/{id}/reversals` | yes | Puts back what it replaced                            |

There is no `PUT`, `PATCH` or `DELETE`.

```http
POST /v1/publications
Authorization: Bearer coach_…
Content-Type: application/json
Idempotency-Key: 5f0c2f6e-3a52-4d0b-9f43-0b7a3c1f7a55

{
  "description": "A short strength workout",
  "entries": [
    {
      "collection": "workouts",
      "id": "heavy-only",
      "replaces": null,
      "status": "active",
      "content": {
        "id": "heavy-only",
        "name": "Heavy only",
        "blocks": ["hinge-practice", "heavy-deadlifts"]
      }
    }
  ]
}
```

- **All of it or nothing.** A new exercise, a block with it and a workout with that
  block go in one publication, of at most 50 entries.
- **`replaces`** is the version you changed, or null for something new. If someone else
  was first, the answer is 409: read it again.
- **`Idempotency-Key`** makes it safe to try again. The same key and body publish once,
  and the second answer has `Idempotency-Replayed: true`.
- **To retire** an item, send `"status": "retired"` without a `content`. The app stops
  offering it, and still has it for whatever uses it.
- **Errors** are `application/problem+json` ([RFC 9457](https://www.rfc-editor.org/rfc/rfc9457)).
  Go by the `type`, and read the `detail`.
- **The Worker reads every publication with the app's own Elm code**
  (`src/Library/Check.elm`), and refuses what the app could not read or run.

### When a key leaks

Whoever has it can add publications, up to 200 entries a day, until you revoke it. They
cannot change or delete anything: the Worker has no code for it, and triggers in the
database refuse it. Revoke the key, and reverse what it published:

```sql
UPDATE keys SET revoked_at = datetime('now') WHERE name = 'claude-code'
```

A key says who published. The database has only its hash. This does not protect against
a leaked Cloudflare token, which can delete the database itself. D1's Time Travel can
bring back an earlier state, but not a deleted database.

### Set it up

There are two databases, `coach-library` for main and `coach-library-previews` for every
preview, so that the code of a branch never touches the real one. For each of them:

```sh
pnpm exec cf d1 create --name <name>
```

The next deploy finds it by its name and fills it. Then make a key, and run the SQL that
this prints:

```sh
pnpm run key:new claude-code
```

Give the key to Claude Code as a network secret for the host, never in a chat.

Until there is a database, a preview goes out without one: `/v1/library` fails and the
app keeps the library it has. A deploy of main fails, and what was there stays.
That is also how `pnpm run dev` starts.

### Change a table

1. Change `server/schema.ts`.
2. `pnpm run migration:new --name <what-it-adds>` writes the SQL to `server/migrations/`.
   For what Drizzle has no word for, such as a trigger, add `--custom` and write it
   yourself.
3. Push. The deploy applies the migration just before the code that needs it: a push to
   a branch in the database that all previews share, and main in the real one.

The checks fail when the schema has something that no migration makes, and when a
migration does more than add. The deploy refuses the second too, because Cloudflare does
not wait for the checks. For some changes, such as a new check on a column, Drizzle copies
a table and drops the old one. That passes by the triggers and removes them, so find a way
that adds: a new column or a new table.

A migration is applied once, so never change one that you pushed: add another. The old
code runs until the deploy is done, so it has to work with the new tables: give a new
column a default, or let it be empty.

### On the phone

The app works without the server. It starts with the library that is compiled in
(`Workouts/Library.elm`, `Exercises/Library.elm`), downloads the newest at every start
and when you come back to it, and saves that. An item that this version of the app
cannot read is left out, with what is made of it. An APK built on a computer keeps the
library of its own code.

Rust saves three files (`src-tauri/src/saved.rs`), and a browser uses its local storage:

- `library`: the last download.
- `own`: your own workouts, blocks and exercises. They never leave the phone, so nobody
  else's content needs moderating. Android backs up the app's files, up to 25 MB. An
  item that the app cannot read is kept as it is, for a version that can.
- `choices`: which workouts today's is picked from. They are chosen once a day, so that
  a download does not change the workout of the day.

Your own ids start with `own-`, and the server refuses those.

### Limits

Checked in December 2026. The free plan allows 100,000 requests a day, and 10 ms of CPU
for each. When nothing changed, the answer to a download is a 304 without the library.
Publishing runs the Elm check on the whole library, and is the first to outgrow this.

Workouts from a box are published to everyone. Ask the box first, and write them in our
own words.
