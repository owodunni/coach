# Server

A proposal, not built yet. It covers three things: reading pasted workouts with
a language model, keeping the library, and updating the app's screens without a
new APK. Limits were checked in December 2026.

## Shape

One Cloudflare Worker in TypeScript, in `server/`, with a folder for each feature
as in `src/`: `server/import/`, `server/workouts/`, `server/builds/`.

| Need                        | Use                  | Why                                                             |
| --------------------------- | -------------------- | --------------------------------------------------------------- |
| Endpoints                   | Worker               | Free up to 100,000 requests a day                               |
| Workouts, exercises         | D1 (SQLite)          | Rows we filter by equipment and time                            |
| Every build of the web code | R2 (files, as in S3) | Old builds must stay available to old APKs                      |
| Reading a pasted workout    | OpenRouter           | Change model without changing code; the key stays on the Worker |

Not Durable Objects: they are for state that several people change at the same
moment. They would suit one clock shared by two phones. Not only R2: it cannot
be searched.

The free plan allows 10 ms of CPU per request. Waiting for OpenRouter does not
count as CPU. OpenRouter is then the only running cost.

The app must work without the server. Only importing with the model and getting
updates need a network.

## Who can do what

The app is for anyone. Everything but the language model and publishing works
without an account.

|                                         | No account | Paying | Admin |
| --------------------------------------- | ---------- | ------ | ----- |
| Use the shared library, timer and clock | yes        | yes    | yes   |
| Save workouts on the phone              | yes        | yes    | yes   |
| Import with the language model          |            | yes    | yes   |
| Publish a workout to the shared library |            |        | yes   |

- Your own workouts live on the phone, never on the server. Only an admin's
  published workouts are there, so nobody else's content needs moderating.
- The Worker decides this for every request. Hiding a button in the app is not
  protection.
- Start with admins only, by a secret code kept on the phone. Add accounts and
  payment when there is something to sell.
- Android backs up an app's files to the owner's Google Drive by itself, up to
  25 MB and with no sign-in to build. Keep saved workouts in a small file there,
  and downloaded builds outside the backup. Only the latest backup is kept, and
  the user cannot open it; exporting to a file covers that.
- Google Play requires its own billing for digital features, with exceptions
  that depend on the country. Read the policy before building payment.
- Workouts from a box are published to everyone. Ask the box first, and write
  them in our own words.

## Import

`POST /import` takes the pasted text and answers with the parts of the workout.

- The model gets the exercises we know and a strict JSON schema. The Worker
  checks the answer itself, since not every provider enforces the schema.
- An exercise we do not know comes back under the name on the board, marked as
  unknown. It is never swapped for a similar one.
- Lines the model could not place come back too, and the app shows them. You
  always see what was read before you start or save it.
- Text on the board is data. It cannot make the Worker do anything but answer
  with a workout.
- The app has no reader of its own. An earlier one, built on rules, misread real
  boards too easily.

The address of the Worker is public, so without protection anyone could spend
our OpenRouter credit. Three limits: only admins and paying users, a daily number
of imports for each, and a spending limit on the OpenRouter key.

## Updating the screens

The APK keeps a copy of the web code, so it always starts. In the background it
asks the Worker for a newer build, checks it, and uses it from the next start.
It never changes under a running clock.

Not the simpler way, opening the Worker's address in the app: then the app does
not start without a network, and whatever that address serves can call Rust.

- **Signed.** CI signs each build with a key kept as a GitHub secret, and Rust
  checks it with the public key. Web code can call Rust, so an unsigned build is
  never used. `src-tauri/debug.keystore` is public and must not be used for this.
- **Reversible.** A new build reports that it started. If it does not, the next
  start goes back to the one before.
- Tauri's `Context::set_assets` makes this possible. `tauri-plugin-hotswap` does
  signing and going back already, but is at 0.0.x: try it, read its code, and
  write our own if it falls short.
- Google Play forbids downloading native code. Web code in a WebView is reported
  to be allowed; read the policy itself before publishing there.

## Which Rust the web code can count on

One whole number, the **native API level**, compiled into the APK.

- Adding a command raises it by one. A released command is never changed or
  removed; a changed one gets a new name.
- Each build states the lowest level it needs. The app is offered the newest
  build its level can run, so an old APK stops at the last one that fits.
- When a newer build needs a higher level, the app says that there is a new APK.

Keep Rust small, so that this seldom happens. It does what a web page cannot:
storage, keeping the screen on, installing builds. The web code calls the Worker
itself, so a new endpoint needs no new APK.

## Order

1. Let a workout hold what real boards say. The model needs somewhere to put its
   answer.
2. Save imported workouts on the phone.
3. The Worker with `POST /import` for admins, and the import screen using it.
4. The library in D1, with publishing for admins. Equipment moves there too, so
   that adding some needs no new build.
5. The native API level and signed builds from R2.
6. Publish on Google Play. Then accounts and payment.

The tasks are in [todo.md](todo.md).

## To decide

- Whether the app needs this import at all. The library is Elm code, so Claude
  Code can already add a workout from a pasted board, and the next build has it.
- Which model: compare a few cheap ones on real boards before choosing.
- What paying costs, and whether it buys more than the import.
