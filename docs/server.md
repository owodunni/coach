# Server

One Cloudflare Worker, `coach`, described in `cloudflare.config.ts`. It serves the
web app at `coach.jardoole.xyz`, and has no code of its own yet.

## Deploys

Cloudflare builds every push itself, through its connection to GitHub.

| Push to     | Command                   | Address                        |
| ----------- | ------------------------- | ------------------------------ |
| main        | `npx cf deploy`           | `coach.jardoole.xyz`           |
| `fix-timer` | `pnpm run deploy:preview` | `fix-timer.coach.jardoole.xyz` |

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
