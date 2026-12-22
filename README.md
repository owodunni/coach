# coach

A [Tauri 2](https://tauri.app) app, currently the `vanilla-ts` hello world
template. Android is the only target built in CI.

## Install on a phone

Every push builds an APK for arm64 phones:

1. Sign in to GitHub on the phone and open the latest run of the **Android**
   workflow under the Actions tab.
2. Download `coach-debug.apk` from the run's artifacts.
3. Open it, and allow installs from your browser if Android asks.

Builds are signed with `src-tauri/debug.keystore`, so a new APK installs over
the old one. That key is public: use it for debug builds only, never a release.

## Develop

Needs Node 22, Rust and the
[Tauri prerequisites](https://tauri.app/start/prerequisites/), including the
Android SDK and NDK.

```sh
npm install
npm run tauri android dev   # device or emulator
npm run tauri dev           # desktop window
```
