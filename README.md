# coach

A CrossFit coach for training at home: a workout of the day that fits your time,
equipment and company, and a clock that takes you through it.
[docs/product.md](docs/product.md) says what it should become,
[docs/language.md](docs/language.md) where our words are defined,
[docs/todo.md](docs/todo.md) what to build next, and
[docs/server.md](docs/server.md) how it updates itself, and the server it needs.

It is a [Tauri 2](https://tauri.app) app with its UI in
[Elm](https://elm-lang.org) and [Tailwind](https://tailwindcss.com). Android is
the only target built in CI. Other phones use the web app.

## Install on a phone

CI builds an APK for arm64 phones:

- **main:** [download the latest build](https://github.com/owodunni/coach/releases/download/main-latest/coach.apk).
  The link always serves the newest one and needs no sign-in.
- **Pull requests:** a comment opens the web code in the Coach you already have.
  Another links to an APK, if the native code changed.

Open the file and allow installs from your browser if Android asks. The app from
main then updates its screens by itself, and says when it needs a new APK.

Pull request and local builds are debug builds. One from a pull request offers its
newer builds, and changes only when you accept. They install beside the real app
as "coach debug" (`com.owodunni.coach.debug`), and are signed with
`src-tauri/debug.keystore`. That key is public: never sign a release with it.

Builds of main are signed with a private key. It is kept in the `release`
environment on GitHub, which only main can use, as `ANDROID_KEYSTORE_BASE64` and
`ANDROID_KEYSTORE_PASSWORD`. Keep a backup: without that key, nobody can update
an installed app.

### iPhone

1. Update to iOS 18.4 or newer. Before that, the screen locks during a workout.
2. Open [coach.jardoole.xyz](https://coach.jardoole.xyz) in Safari.
3. Tap Share, then "Add to Home Screen". Always open Coach from there: it does not
   share your own workouts with Safari.

Turn silent mode off to hear the beeps, and stay in Coach during the workout. It updates
by itself, and shows a new version after you close it completely.

## Develop

Needs Node 24, pnpm, Rust through [rustup](https://rustup.rs) and the
[Tauri prerequisites](https://tauri.app/start/prerequisites/), including the
Android SDK and NDK. The checks also need Go, ShellCheck and Java 11 or newer.

```sh
pnpm run setup               # dependencies and the test browser
pnpm run tauri android dev   # device or emulator
pnpm run tauri dev           # desktop window
pnpm run dev                 # in a browser, without the Android shell
pnpm run key:new <name>      # a key for the library, see docs/server.md
pnpm run check               # every lint, build and test
pnpm run format              # fix formatting
```

CI runs only what a change can affect: `lint.yml` always, `web.yml` unless only Rust
or Markdown changed, and `rust.yml` and `android.yml` when the native code did. On main,
`android.yml` builds an APK for new web code too.

[AGENTS.md](AGENTS.md) describes the architecture and conventions.
