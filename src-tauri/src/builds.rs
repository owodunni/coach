//! Which web app to run: the copy in the APK, a newer one downloaded
//! since, or a pull request's preview. `docs/server.md` explains the rules.

pub mod assets;
mod bundle;

use std::{
    fs, io,
    path::PathBuf,
    sync::{Arc, Mutex, MutexGuard, PoisonError},
};

use base64::{Engine, prelude::BASE64_STANDARD};
use serde::Serialize;
use tauri::{
    Runtime, State,
    ipc::{CommandArg, CommandItem, InvokeError},
};

use bundle::{BuildInfo, Bundle, Rejected, Verifier};

/// Raise it by one when the web app starts to use a new command, or `bundle.signed`
/// changes format: older APKs then refuse the web app. `vite.config.ts` reads it.
const NATIVE_API_VERSION: u32 = 2;

/// A web app downloaded to replace the one in the APK at the next start. It does
/// not replace the current one until it has started correctly.
const CANDIDATE: &str = "candidate.signed";
/// The candidate while it starts for the first time.
const STARTING: &str = "starting.signed";
/// The last one that started correctly.
const CURRENT: &str = "current.signed";
/// The last one that did not. It may only have been closed too early, so it can be
/// downloaded again for a second try.
const UNFINISHED: &str = "unfinished.signed";
/// The last one that did not start twice. Kept so that it is not downloaded again.
const FAILED: &str = "failed.signed";

pub struct Builds {
    apk: BuildInfo,
    verifier: Verifier,
    folder: Option<PathBuf>,
    installed: Option<Arc<Bundle>>,
    preview: Option<Arc<Bundle>>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Status {
    apk: BuildInfo,
    follows_main: bool,
    newest_build_seen: u64,
    preview: Option<String>,
}

impl Builds {
    fn new(apk: BuildInfo, verifier: Verifier) -> Self {
        Self {
            apk,
            verifier,
            folder: None,
            installed: None,
            preview: None,
        }
    }

    fn load(&mut self, folder: PathBuf) {
        self.folder = Some(folder);
        self.show_installed();
    }

    /// Nothing when the copy in the APK is the one to show.
    fn shown(&self) -> Option<Arc<Bundle>> {
        self.preview.clone().or_else(|| self.installed.clone())
    }

    fn status(&self) -> Status {
        Status {
            apk: self.apk.clone(),
            // A debug build is for trying other code than main's.
            follows_main: !cfg!(debug_assertions),
            newest_build_seen: self.newest_build_seen(),
            preview: self
                .preview
                .as_ref()
                .and_then(|bundle| bundle.info.preview.clone()),
        }
    }

    fn install(&self, signed: &[u8]) -> Result<(), Rejected> {
        let info = self.open(signed)?.info;
        if info.preview != self.apk.preview {
            return Err(Rejected::WrongKind);
        }
        if info.built_at <= self.newest_build_seen() {
            return Err(Rejected::NotNewer);
        }
        self.write(CANDIDATE, signed)
            .map_err(|_| Rejected::NoStorage)
    }

    fn show_installed(&mut self) {
        self.preview = None;
        self.give_up_on_starting();
        self.installed = self
            .start_candidate()
            .or_else(|| self.read(CURRENT))
            .map(Arc::new);
    }

    /// One that is still starting never got as far as `confirm_started`.
    fn give_up_on_starting(&self) {
        let built_at = |file| self.read(file).map(|bundle| bundle.info.built_at);
        let first_try =
            built_at(STARTING).is_some_and(|starting| built_at(UNFINISHED) != Some(starting));
        let _ = self.rename(STARTING, if first_try { UNFINISHED } else { FAILED });
    }

    fn start_candidate(&self) -> Option<Bundle> {
        let candidate = self.read(CANDIDATE)?;
        self.rename(CANDIDATE, STARTING).ok()?;
        Some(candidate)
    }

    fn confirm_started(&self) -> Result<(), Rejected> {
        // A preview that starts says nothing about the installed one behind it.
        if self.preview.is_some() {
            return Ok(());
        }
        match self.rename(STARTING, CURRENT) {
            Err(error) if error.kind() != io::ErrorKind::NotFound => Err(Rejected::NoStorage),
            _ => Ok(()),
        }
    }

    fn start_preview(&mut self, signed: &[u8]) -> Result<(), Rejected> {
        let bundle = self.open(signed)?;
        if bundle.info.preview.is_none() {
            return Err(Rejected::WrongKind);
        }
        self.preview = Some(Arc::new(bundle));
        Ok(())
    }

    fn newest_build_seen(&self) -> u64 {
        [CANDIDATE, STARTING, CURRENT, FAILED]
            .into_iter()
            .filter_map(|file| self.read(file))
            .map(|bundle| bundle.info.built_at)
            .fold(self.apk.built_at, u64::max)
    }

    fn open(&self, signed: &[u8]) -> Result<Bundle, Rejected> {
        let bundle = self.verifier.open(signed)?;
        if bundle.info.native_api_version > NATIVE_API_VERSION {
            return Err(Rejected::NeedsNewApp);
        }
        Ok(bundle)
    }

    /// Nothing for a file this APK cannot use: one older than the APK, of another
    /// preview, signed with another key, or cut off while it was written.
    fn read(&self, file: &str) -> Option<Bundle> {
        let signed = fs::read(self.path(file).ok()?).ok()?;
        self.open(&signed).ok().filter(|Bundle { info, .. }| {
            info.preview == self.apk.preview && info.built_at > self.apk.built_at
        })
    }

    fn write(&self, file: &str, signed: &[u8]) -> io::Result<()> {
        fs::create_dir_all(self.path("")?)?;
        fs::write(self.path(file)?, signed)
    }

    fn rename(&self, from: &str, to: &str) -> io::Result<()> {
        fs::rename(self.path(from)?, self.path(to)?)
    }

    fn path(&self, file: &str) -> io::Result<PathBuf> {
        let folder = self.folder.as_ref().ok_or(io::ErrorKind::NotFound)?;
        Ok(folder.join(file))
    }
}

type SharedBuilds = Arc<Mutex<Builds>>;

fn lock(builds: &SharedBuilds) -> MutexGuard<'_, Builds> {
    builds.lock().unwrap_or_else(PoisonError::into_inner)
}

/// What the commands work on. Unlike `State` it is `Copy`, so taking it by value,
/// as Tauri requires, does not look like a mistake to Clippy.
#[derive(Clone, Copy)]
pub struct TheBuilds<'a>(&'a SharedBuilds);

impl<'a, R: Runtime> CommandArg<'a, R> for TheBuilds<'a> {
    fn from_command(command: CommandItem<'a, R>) -> Result<Self, InvokeError> {
        State::from_command(command).map(|state: State<'a, SharedBuilds>| Self(state.inner()))
    }
}

/// Tauri cannot pass bytes from the web app to Rust on Android, only text.
fn from_base64(signed: &str) -> Result<Vec<u8>, Rejected> {
    BASE64_STANDARD
        .decode(signed)
        .map_err(|_| Rejected::Unreadable)
}

#[tauri::command(async)]
pub fn build_status(builds: TheBuilds<'_>) -> Status {
    lock(builds.0).status()
}

#[tauri::command(async)]
pub fn confirm_started(builds: TheBuilds<'_>) -> Result<(), Rejected> {
    lock(builds.0).confirm_started()
}

#[tauri::command(async)]
pub fn install_update(builds: TheBuilds<'_>, signed: &str) -> Result<(), Rejected> {
    lock(builds.0).install(&from_base64(signed)?)
}

#[tauri::command(async)]
pub fn show_installed(builds: TheBuilds<'_>) {
    lock(builds.0).show_installed();
}

#[tauri::command(async)]
pub fn start_preview(builds: TheBuilds<'_>, signed: &str) -> Result<(), Rejected> {
    lock(builds.0).start_preview(&from_base64(signed)?)
}

#[cfg(test)]
mod tests {
    use tempfile::TempDir;

    use super::{
        Builds, NATIVE_API_VERSION,
        bundle::{
            BuildInfo, Rejected,
            testing::{Signer, preview, release},
        },
    };

    const IN_APK: u64 = 10;

    struct Phone {
        signer: Signer,
        cache: TempDir,
    }

    impl Phone {
        fn new() -> Self {
            Self {
                signer: Signer::new(),
                cache: tempfile::tempdir().unwrap(),
            }
        }

        fn start(&self) -> Builds {
            self.start_apk(release(IN_APK))
        }

        fn start_apk(&self, apk: BuildInfo) -> Builds {
            let mut builds = Builds::new(apk, self.signer.verifier());
            builds.load(self.cache.path().join("builds"));
            builds
        }

        fn install(&self, builds: &Builds, info: &BuildInfo) -> Result<(), Rejected> {
            builds.install(&self.signer.sign(info))
        }

        fn update_to(&self, built_at: u64) {
            self.install(&self.start(), &release(built_at)).unwrap();
            self.start().confirm_started().unwrap();
        }
    }

    fn shown(builds: &Builds) -> Option<u64> {
        builds.shown().map(|bundle| bundle.info.built_at)
    }

    #[test]
    fn shows_an_update_from_the_next_start_and_keeps_it() {
        let phone = Phone::new();
        let builds = phone.start();
        phone.install(&builds, &release(20)).unwrap();
        assert_eq!(shown(&builds), None);

        let builds = phone.start();
        assert_eq!(shown(&builds), Some(20));
        builds.confirm_started().unwrap();

        assert_eq!(shown(&phone.start()), Some(20));
    }

    #[test]
    fn goes_back_from_an_update_that_never_started() {
        let phone = Phone::new();
        phone.update_to(20);
        phone.install(&phone.start(), &release(30)).unwrap();
        assert_eq!(shown(&phone.start()), Some(30));

        let builds = phone.start();
        assert_eq!(shown(&builds), Some(20));
        phone.install(&builds, &release(40)).unwrap();
        assert_eq!(shown(&phone.start()), Some(40));
    }

    #[test]
    fn gives_an_update_that_never_started_one_more_try() {
        let phone = Phone::new();
        phone.update_to(20);
        for _ in 0..2 {
            phone.install(&phone.start(), &release(30)).unwrap();
            assert_eq!(shown(&phone.start()), Some(30));
            assert_eq!(shown(&phone.start()), Some(20));
        }

        assert_eq!(
            phone.install(&phone.start(), &release(30)),
            Err(Rejected::NotNewer)
        );
    }

    #[test]
    fn keeps_an_update_that_was_closed_early_and_then_started() {
        let phone = Phone::new();
        phone.install(&phone.start(), &release(20)).unwrap();
        phone.start();
        phone.update_to(20);

        assert_eq!(shown(&phone.start()), Some(20));
    }

    #[test]
    fn goes_back_from_an_update_that_was_cut_off_while_saving() {
        let phone = Phone::new();
        phone.update_to(20);
        let signed = phone.signer.sign(&release(30));
        let builds = phone.start();
        builds.write("candidate.signed", &signed[..100]).unwrap();

        assert_eq!(shown(&phone.start()), Some(20));
        assert_eq!(phone.install(&builds, &release(30)), Ok(()));
    }

    #[test]
    fn shows_an_accepted_update_at_once() {
        let phone = Phone::new();
        let mut builds = phone.start();
        phone.install(&builds, &release(20)).unwrap();
        builds.show_installed();

        assert_eq!(shown(&builds), Some(20));
    }

    #[test]
    fn prefers_a_newer_apk() {
        let phone = Phone::new();
        phone.update_to(20);

        assert_eq!(shown(&phone.start_apk(release(30))), None);
    }

    #[test]
    fn tells_the_age_of_the_apk_and_not_of_the_update_it_shows() {
        let phone = Phone::new();
        phone.update_to(20);

        let status = phone.start().status();
        assert_eq!((status.apk.built_at, status.newest_build_seen), (10, 20));
    }

    #[test]
    fn installs_only_newer_builds_of_what_the_apk_follows() {
        let phone = Phone::new();
        for (apk, update, expected) in [
            (release(10), release(10), Err(Rejected::NotNewer)),
            (release(10), preview(20, "a"), Err(Rejected::WrongKind)),
            (preview(10, "a"), release(20), Err(Rejected::WrongKind)),
            (preview(10, "a"), preview(20, "b"), Err(Rejected::WrongKind)),
            (preview(10, "a"), preview(20, "a"), Ok(())),
        ] {
            assert_eq!(phone.install(&phone.start_apk(apk), &update), expected);
        }
    }

    #[test]
    fn the_apk_of_another_preview_ignores_what_was_downloaded() {
        let phone = Phone::new();
        let first = preview(IN_APK, "fix-timer");
        phone
            .install(&phone.start_apk(first.clone()), &preview(20, "fix-timer"))
            .unwrap();

        assert_eq!(shown(&phone.start_apk(preview(15, "other"))), None);
        assert_eq!(shown(&phone.start_apk(first)), Some(20));
    }

    #[test]
    fn refuses_a_build_that_needs_a_newer_apk() {
        let phone = Phone::new();
        let newer = BuildInfo {
            native_api_version: NATIVE_API_VERSION + 1,
            ..release(20)
        };

        assert_eq!(
            phone.install(&phone.start(), &newer),
            Err(Rejected::NeedsNewApp)
        );
    }

    #[test]
    fn shows_a_preview_until_it_is_left_or_the_app_starts_again() {
        let phone = Phone::new();
        let mut builds = phone.start();
        builds
            .start_preview(&phone.signer.sign(&preview(5, "fix-timer")))
            .unwrap();
        assert_eq!(builds.status().preview.as_deref(), Some("fix-timer"));
        assert_eq!(shown(&builds), Some(5));
        assert_eq!(shown(&phone.start()), None);

        builds.show_installed();
        assert_eq!(builds.status().preview, None);
        assert_eq!(shown(&builds), None);
    }

    #[test]
    fn does_not_open_a_release_as_a_preview() {
        let phone = Phone::new();
        let result = phone
            .start()
            .start_preview(&phone.signer.sign(&release(20)));

        assert_eq!(result, Err(Rejected::WrongKind));
    }

    #[test]
    fn a_preview_that_starts_does_not_confirm_the_update_behind_it() {
        let phone = Phone::new();
        phone.install(&phone.start(), &release(20)).unwrap();
        let mut builds = phone.start();
        builds
            .start_preview(&phone.signer.sign(&preview(30, "fix-timer")))
            .unwrap();
        builds.confirm_started().unwrap();

        assert_eq!(shown(&phone.start()), None);
    }
}
