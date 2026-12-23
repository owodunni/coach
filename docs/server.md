# Server

One Cloudflare Worker, `coach`, described in `cloudflare.config.ts`. It serves the
web app at `coach.jardoole.xyz`. Its code, in `server/`, only answers `/health` so
far.

## Deploys

Cloudflare builds every push itself, through its connection to GitHub.

| Push to     | Command                   | Address                        |
| ----------- | ------------------------- | ------------------------------ |
| main        | `npx cf deploy`           | `coach.jardoole.xyz`           |
| `fix-timer` | `pnpm run deploy:preview` | `fix-timer.coach.jardoole.xyz` |

Each address also has `build.json`, which says what the build is, and `bundle.json`,
every file of the web app in one signed file. GitHub builds the APKs
(`.github/workflows/android.yml`).

## Updates

The APK comes with a copy of the web app, so it always starts, also without a network.

1. In the background, the app downloads the newest `bundle.json` of main.
2. Rust checks its signature and saves it (`src-tauri/src/builds.rs`).
3. The next start shows it. If it does not get going, the start after that goes back
   to the one before.

An APK is only needed when `src-tauri/` changed. The app then offers the newest one.
`src-tauri/native-api-version.txt` says which Rust commands there are. A web app that
needs a newer version than the APK has is not installed.

A pull request gets a debug APK, "coach debug", which installs beside Coach and asks
before it updates. Its comment also has a link that opens the preview in any Coach,
until you leave it.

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

## Later: workouts and exercises

Not built. Limits were checked in December 2026.

- **D1** (SQLite) holds them, because we filter by equipment and time. R2 cannot be
  searched.
- The phone keeps a copy. The app must work without the server.
- Everyone can read the shared library. Only an admin can publish to it, and the
  Worker checks that for every request. A secret code on the phone is enough to
  start with.
- Your own workouts stay on the phone, never on the server, so nobody else's content
  needs moderating. Android backs up the app's files, up to 25 MB.
- Workouts from a box are published to everyone. Ask the box first, and write them in
  our own words.
- The free plan allows 100,000 requests a day, and 10 ms of CPU for each.

Reading pasted workouts with a language model is a separate question, in
[todo.md](todo.md).
