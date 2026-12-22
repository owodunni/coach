# Finish the updates and previews

What is left before `claude/kind-archimedes-h984bw` can be merged. Delete this file
as the last commit before merging: [server.md](server.md) explains what stays true.

## Where it stands

- The code is done and pushed, on top of main at `90c62ea`. There is no pull request
  yet.
- Lint and all tests pass. A debug APK was built from an earlier commit of the
  branch, before "coach debug" could update and before the keys were split.
- The signed APK of main already works: `main-latest` has `coach.apk`.
- **Never run yet:** the Cloudflare and preview workflows, anything against the real
  Cloudflare, and the app on a phone.

## 1. Get the branch

```sh
git fetch origin
git switch claude/kind-archimedes-h984bw
pnpm install
```

## 2. Create the two keys

`release` signs updates of Coach. `preview` signs builds of pull requests, whose own
code could read the key. Give each its own password.

```sh
pnpm tauri signer generate -w ~/coach-releases.key
pnpm tauri signer generate -w ~/coach-previews.key
cp ~/coach-releases.key.pub src-tauri/releases.pub
cp ~/coach-previews.key.pub src-tauri/previews.pub
git add src-tauri/releases.pub src-tauri/previews.pub
git commit -m "Add the public keys for web builds"
git push
```

- [ ] Both `.pub` files are committed. Never commit the `.key` files.
- [ ] Both keys and passwords are backed up.

Do this before merging. An APK built without the `.pub` files refuses every update,
and can only be replaced by hand.

## 3. Cloudflare

- [ ] Open Workers & Pages once, so that the account gets its `workers.dev` address.
- [ ] Copy the account ID.
- [ ] Create a token for `release`: may edit **Cloudflare Pages** and **Workers
      Scripts**.
- [ ] Create a token for `preview`: may edit **Cloudflare Pages** only.

## 4. GitHub

- [ ] Settings, Secrets and variables, Actions, Variables: add the repository
      variable `CLOUDFLARE_ACCOUNT_ID`. This turns the Cloudflare jobs on, so add it
      after the secrets.
- [ ] Settings, Environments: check that `release` still allows only main.
- [ ] Create the environment `preview`, open to any branch and without reviewers.
- [ ] Add these to both environments, and not as repository secrets:

| Secret                        | In `release`               | In `preview`               |
| ----------------------------- | -------------------------- | -------------------------- |
| `CLOUDFLARE_API_TOKEN`        | The token for both         | The token for only Pages   |
| `BUILDS_PRIVATE_KEY`          | `cat ~/coach-releases.key` | `cat ~/coach-previews.key` |
| `BUILDS_PRIVATE_KEY_PASSWORD` | Its password               | Its password               |

`ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD` stay in `release` as they
are.

## 5. Open the pull request, and test it

- [ ] CI, Android and Cloudflare are green.
- [ ] The Cloudflare log says `coach-owodunni.pages.dev`. If the name was taken,
      choose another in `wrangler.json` and push.
- [ ] There are two comments: "Download APK" and "Open in Coach".
- [ ] Install the APK from the comment. It appears as "coach debug", beside Coach.
- [ ] "Open in Coach" opens the preview in "coach debug", and "Leave the preview"
      closes it.
- [ ] Push a commit. This pull request changes `src-tauri/`, so "coach debug" offers
      a new APK at its next start, not "Update now". Wait until the Android job is
      done before you download it.

The Coach from main cannot open previews until this is merged.

## 6. Merge

- [ ] Main has not moved on without the branch: `git log HEAD..origin/main`.
- [ ] Delete this file, and run `pnpm run check`.
- [ ] Merge. Android, then its `announce` job, and Cloudflare with its `worker` job
      are green on main.
- [ ] `https://apk.coach-owodunni.pages.dev/build.json` and
      `https://native-1.coach-owodunni.pages.dev/build.json` answer.
- [ ] Install [coach.apk](https://github.com/owodunni/coach/releases/download/main-latest/coach.apk).
      Uninstall Coach first if yours was signed with the debug key.

## 7. Test the rest with a small pull request

Change only a text in `src/`, so that no new APK is needed.

- [ ] "Open in Coach" shows it in the real Coach.
- [ ] Install its APK, then push another text: "coach debug" offers "Update now", and
      keeps the new build after a restart.
- [ ] Merge it. Coach downloads it at one start and shows it at the next.
- [ ] Closing the pull request removes its APK from the `previews` release.
- [ ] Take "Turn on updates and previews" off [todo.md](todo.md).

## Good to know

- A pull request that changes `src-tauri/` asks for a new APK after every push, also
  when that push only changed the screens.
- Every change to `src-tauri/` on main makes Coach offer a new APK, also the Rust
  updates from Dependabot. "Not now" lasts until the next start.
- Forks and Dependabot get no preview.
- Cloudflare cannot limit a token to one Pages project. With the preview token, a
  branch could replace the site or stop updates, but not forge one.
