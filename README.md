# coach

A [Tauri 2](https://tauri.app) app with its UI in [Elm](https://elm-lang.org)
and [Tailwind](https://tailwindcss.com), currently a hello world. Android is the
only target built in CI.

## Install on a phone

CI builds an APK for arm64 phones:

- **main:** [download the latest build](https://github.com/owodunni/coach/releases/download/main-latest/coach-debug.apk).
  The link always serves the newest one and needs no sign-in.
- **Pull requests:** a comment on the PR links to its APK and is updated on
  every push. GitHub requires you to be signed in to download it.

Open the file and allow installs from your browser if Android asks.

Builds are signed with `src-tauri/debug.keystore`, so a new APK installs over
the old one. That key is public: use it for debug builds only, never a release.

## Develop

Needs Node 24, Rust and the
[Tauri prerequisites](https://tauri.app/start/prerequisites/), including the
Android SDK and NDK. The checks also need Go and ShellCheck.

```sh
npm run setup               # dependencies and the test browser
npm run tauri android dev   # device or emulator
npm run tauri dev           # desktop window
npm run dev                 # UI only, in a browser, without the Rust backend
npm run check               # every lint, build and test, as in CI
npm run format              # fix formatting
```

[AGENTS.md](AGENTS.md) describes the architecture and conventions.
