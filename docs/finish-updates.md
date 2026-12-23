# Finish the updates and previews

What is left before `claude/kind-archimedes-h984bw` can be merged. Delete this file
as the last commit before merging: [server.md](server.md) explains what stays true.

**Never run yet:** a build on Cloudflare, the changed Android workflow, and the app
on a phone.

## 1. Cloudflare

- [x] Both keys are created, and their `.pub` files are committed.
- [ ] Both keys and passwords are backed up. Never commit the `.key` files.
- [ ] The Worker is named `coach`, and has the commands, the build secrets and the
      domain from "Setting it up" in [server.md](server.md).
- [x] Previews cannot read the release key.

## 2. Open the pull request, and test it

- [ ] CI, Android and the build on Cloudflare are green.
- [ ] There are comments with "Download APK" and "Open in Coach".
- [ ] Install the APK from the comment. It appears as "coach debug", beside Coach.
- [ ] "Open in Coach" opens the preview in "coach debug", and "Leave the preview"
      closes it.
- [ ] Push a change of a text: "coach debug" offers "Update now", and keeps the new
      build after a restart.
- [ ] Push a change in `src-tauri/`: "coach debug" offers a new APK. Wait until the
      Android job is done before you download it.

The Coach from main cannot open previews until this is merged.

## 3. Merge

- [ ] Main has not moved on without the branch: `git log HEAD..origin/main`.
- [ ] Delete this file, and run `pnpm run check`.
- [ ] Merge. Android and the build on Cloudflare are green on main.
- [ ] `https://coach.jardoole.xyz/build.json` answers, and the `main-latest` release
      says `nativeChangedAt`.
- [ ] Install [coach.apk](https://github.com/owodunni/coach/releases/download/main-latest/coach.apk).
      Uninstall Coach first if yours was signed with the debug key.

## 4. Test the rest with a small pull request

Change only a text in `src/`, so that no new APK is needed.

- [ ] "Open in Coach" shows it in the real Coach.
- [ ] Merge it. Coach downloads it at one start and shows it at the next.
- [ ] Closing the pull request removes its APK from the `previews` release.
- [ ] Take "Turn on updates and previews" off [todo.md](todo.md).

## Good to know

- Every change to `src-tauri/` on main makes Coach offer a new APK, also the Rust
  updates from Dependabot. "Not now" lasts until the next start.
