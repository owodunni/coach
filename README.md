# coach

A CrossFit coach for training at home: a workout of the day that fits your time,
equipment and company, and a clock that takes you through it.
[docs/product.md](docs/product.md) says what it should become,
[docs/todo.md](docs/todo.md) what to build next, and
[docs/server.md](docs/server.md) proposes a server, which does not exist yet.

It is a [Tauri 2](https://tauri.app) app with its UI in
[Elm](https://elm-lang.org) and [Tailwind](https://tailwindcss.com). Android is
the only target built in CI.

## Install on a phone

CI builds an APK for arm64 phones:

- **main:** [download the latest build](https://github.com/owodunni/coach/releases/download/main-latest/coach.apk).
  The link always serves the newest one and needs no sign-in.
- **Pull requests:** a comment on the PR links to its APK and is updated when
  the app changes. GitHub requires you to be signed in to download it.

Open the file and allow installs from your browser if Android asks.

Pull request and local builds are debug builds. They install beside the real app
as `com.owodunni.coach.debug`, and are signed with `src-tauri/debug.keystore`.
That key is public: never sign a release with it.

Builds of main are signed with a private key. It is kept in the `release`
environment on GitHub, which only main can use, as `ANDROID_KEYSTORE_BASE64` and
`ANDROID_KEYSTORE_PASSWORD`. Keep a backup: without that key, nobody can update
an installed app.

## Develop

Needs Node 24, pnpm, Rust through [rustup](https://rustup.rs) and the
[Tauri prerequisites](https://tauri.app/start/prerequisites/), including the
Android SDK and NDK. The checks also need Go and ShellCheck.

```sh
pnpm run setup               # dependencies and the test browser
pnpm run tauri android dev   # device or emulator
pnpm run tauri dev           # desktop window
pnpm run dev                 # in a browser, without the Android shell
pnpm run check               # every lint, build and test, as in CI
pnpm run format              # fix formatting
```

[AGENTS.md](AGENTS.md) describes the architecture and conventions.
