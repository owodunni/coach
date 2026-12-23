# Server

It covers three things: reading pasted workouts with a language model, keeping
the library, and updating the app's screens without a new APK. Only the updates
are built; the rest is a proposal. Limits were checked in December 2026.

## Shape

One Cloudflare Worker in TypeScript, in `server/`, with a folder for each feature
as in `src/`: `server/import/`, `server/workouts/`. It only answers `/health` so
far. The same Worker serves the web code. `cloudflare.config.ts` describes it, and
Cloudflare builds and deploys it from GitHub.

| Need                     | Use         | Why                                                             |
| ------------------------ | ----------- | --------------------------------------------------------------- |
| Endpoints                | Worker      | Free up to 100,000 requests a day                               |
| Workouts, exercises      | D1 (SQLite) | Rows we filter by equipment and time                            |
| Builds of the web code   | Worker      | Its static files, with an address for each branch               |
| Reading a pasted workout | OpenRouter  | Change model without changing code; the key stays on the Worker |

Not Durable Objects: they are for state that several people change at the same
moment. They would suit one clock shared by two phones. Not R2 for
the library: it cannot be searched.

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
asks the Worker for a newer build, checks it, and uses it from the next start. It
never changes under a running clock.

Not the simpler way, opening the address of the site in the app: then the app
does not start without a network, and whatever that address serves can call Rust.

Cloudflare deploys each push to one of these addresses:

| Address                        | Holds                                  |
| ------------------------------ | -------------------------------------- |
| `coach.jardoole.xyz`           | The newest build of main               |
| `fix-timer.coach.jardoole.xyz` | The newest build of branch `fix-timer` |

Both have the site itself, `build.json` with the build's time and native level, and
`bundle.json` with all its files, signed.

- **Signed.** The build signs itself (`cloudflare/signed-build.ts`), and Rust checks
  it. Web code can call Rust, so an unsigned build is never used.
- **Two keys.** The code of a pull request can read the secrets its own build
  gets, before anyone reviewed it. So main signs with a key that only main can use
  (`src-tauri/releases.pub`), and pull requests with another
  (`src-tauri/previews.pub`). What that one signs is only ever shown as a preview,
  and never installed as an update of Coach.
- **Reversible.** A new build reports that it started. If it does not, the next
  start goes back to the one before, and that build is not tried again.
- Not `tauri-plugin-hotswap`, which does this too: it is at 0.0.x, and brings its
  own network and TLS code. The web code downloads instead, and Rust only checks,
  keeps and serves: `src-tauri/src/builds.rs`.
- Google Play forbids downloading native code. Web code in a WebView is reported
  to be allowed; read the policy itself before publishing there.

### A new APK

The app offers the newest APK when `src-tauri/` has changed on main since its own
was built. An APK that differs only in its web code is not worth installing.
`.github/workflows/android.yml` publishes the APK first and writes its time in the
release after, where the app reads it, so what it offers is there to download.

The APK of a pull request is a debug build that installs beside the real app. It
looks only at its own pull request, and asks before it changes, so what you are
testing stays the same until you say so. A local debug build never updates.

### Previews of pull requests

A comment on the pull request links to a page that opens
`coach://preview/fix-timer`, named after the branch by
`cloudflare/preview-name.ts`. The app downloads that build and shows it until you
leave it or the app is closed.

- Any web page can open such a link, so it holds only a name. The app works out
  the addresses of the build and the APK itself; an APK address in the link could
  lead to a fake Coach.
- Forks get no preview.

## Which Rust the web code can count on

One whole number, the **native level**, in `src-tauri/native-level.txt`. It is
compiled into the APK and written into each build.

- Raise it by one when the web code starts to use a new command. A released
  command is never changed or removed; a changed one gets a new name.
- An old APK keeps the last build it got that it can run, and offers the new APK. A
  preview that needs a higher level offers the APK of its pull request.

Keep Rust small, so that this seldom happens. It does what a web page cannot:
storage, keeping the screen on, installing builds. The web code calls the Worker
itself, so a new endpoint needs no new APK.

## Setting it up

Once. Without the `.pub` files the app refuses every download.

1. Create two keys for web builds, each with its own password, outside the
   repository: `pnpm tauri signer generate -w ~/coach-releases.key` and
   `pnpm tauri signer generate -w ~/coach-previews.key`. Copy
   `~/coach-releases.key.pub` over `src-tauri/releases.pub` and
   `~/coach-previews.key.pub` over `src-tauri/previews.pub`, and commit those.
2. Keep a copy of both keys and passwords somewhere safe. Without them, phones need
   a new APK to get updates.
3. In Cloudflare, connect the repository to a Worker named `coach`, with previews on:

   | Setting         | Value                     |
   | --------------- | ------------------------- |
   | Build command   | Empty                     |
   | Deploy command  | `npx cf deploy`           |
   | Preview command | `pnpm run deploy:preview` |

4. Add these build secrets, with other values for production than for previews. If
   previews could read the release key, any branch could sign an update of Coach.

   | Secret                               | For production             | For previews               |
   | ------------------------------------ | -------------------------- | -------------------------- |
   | `TAURI_SIGNING_PRIVATE_KEY`          | `cat ~/coach-releases.key` | `cat ~/coach-previews.key` |
   | `TAURI_SIGNING_PRIVATE_KEY_PASSWORD` | Its password               | Its password               |

   The dashboard cannot give the two different values. `pnpm exec cf builds workers edit`
   can, with `--production-settings-environment-variables` and
   `--previews-base-config-environment-variables`.

   The whole build can read them, also the code of every dependency.

5. Add the domain `coach.jardoole.xyz` to the Worker, for production and previews. A
   deploy of main does this too, but the first pull request comes before that.
6. Install the new APK by hand. Older ones cannot update themselves, and one signed
   with the debug key must be uninstalled first.

## Order

1. Let a workout hold what real boards say. The model needs somewhere to put its
   answer.
2. Save imported workouts on the phone.
3. The Worker with `POST /import` for admins, and the import screen using it.
4. The library in D1, with publishing for admins. Equipment moves there too, so
   that adding some needs no new build.
5. Publish on Google Play. Then accounts and payment.

The tasks are in [todo.md](todo.md).

## To decide

- Whether the app needs this import at all. The library is Elm code, so Claude
  Code can already add a workout from a pasted board, and the next build has it.
- Which model: compare a few cheap ones on real boards before choosing.
- What paying costs, and whether it buys more than the import.
