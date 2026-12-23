//! Which web code the app shows: the copy in the APK, a newer one downloaded
//! since, or a pull request's preview. `docs/server.md` explains the rules.

mod bundle;
mod store;

use std::{
    borrow::Cow,
    path::PathBuf,
    sync::{Arc, Mutex, MutexGuard, PoisonError},
};

use serde::Serialize;
use tauri::{
    Assets, Context, Manager, Runtime, State,
    ipc::{CommandArg, CommandItem, InvokeError},
    plugin::{Builder, TauriPlugin},
    utils::assets::{AssetKey, AssetsIter, CspHash},
};

use bundle::{BUILD_INFO, BuildInfo, Bundle, Rejected, Verifier};
use store::Store;

type SharedBuilds = Arc<Mutex<Builds>>;

pub struct Builds {
    in_apk: BuildInfo,
    verifier: Verifier,
    store: Option<Store>,
    release: Option<Arc<Bundle>>,
    preview: Option<Arc<Bundle>>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Status {
    apk_changed_at: u64,
    apk_preview: Option<String>,
    follows_main: bool,
    native_level: u32,
    newest_known: u64,
    preview: Option<String>,
}

impl Builds {
    fn new(in_apk: BuildInfo, verifier: Verifier) -> Self {
        Self {
            in_apk,
            verifier,
            store: None,
            release: None,
            preview: None,
        }
    }

    fn load(&mut self, folder: PathBuf) {
        let mut store = Store::new(folder, self.in_apk.clone());
        self.release = store.start(&self.verifier).map(Arc::new);
        self.store = Some(store);
    }

    /// Nothing when the copy in the APK is the one to show.
    fn shown(&self) -> Option<Arc<Bundle>> {
        self.preview.clone().or_else(|| self.release.clone())
    }

    fn status(&self) -> Status {
        Status {
            apk_changed_at: self.in_apk.native_changed_at,
            apk_preview: self.in_apk.preview.clone(),
            // A debug build is for trying other code than main's.
            follows_main: !cfg!(debug_assertions),
            native_level: self.verifier.native_level,
            newest_known: self.store.as_ref().map_or(self.in_apk.built_at, |store| {
                store.newest_known(&self.verifier)
            }),
            preview: self
                .preview
                .as_ref()
                .and_then(|preview| preview.info.preview.clone()),
        }
    }

    fn confirm(&mut self) -> Result<(), Rejected> {
        // A preview that starts says nothing about the release behind it.
        match (&self.preview, &mut self.store) {
            (None, Some(store)) => store.confirm(),
            _ => Ok(()),
        }
    }

    fn install(&mut self, signed: &str) -> Result<(), Rejected> {
        self.store
            .as_mut()
            .ok_or(Rejected::NoStorage)?
            .install(signed, &self.verifier)
    }

    fn update_now(&mut self, signed: &str) -> Result<(), Rejected> {
        let store = self.store.as_mut().ok_or(Rejected::NoStorage)?;
        store.install(signed, &self.verifier)?;
        self.release = store.start(&self.verifier).map(Arc::new);
        Ok(())
    }

    fn start_preview(&mut self, signed: &str) -> Result<(), Rejected> {
        let bundle = self.verifier.open(signed)?;
        if bundle.info.preview.is_none() {
            return Err(Rejected::WrongKind);
        }
        self.preview = Some(Arc::new(bundle));
        Ok(())
    }

    fn leave_preview(&mut self) {
        self.preview = None;
    }
}

struct ShownAssets<R: Runtime> {
    in_apk: Box<dyn Assets<R>>,
    builds: SharedBuilds,
}

impl<R: Runtime> Assets<R> for ShownAssets<R> {
    fn get(&self, key: &AssetKey) -> Option<Cow<'_, [u8]>> {
        // A file missing from a downloaded build must stay missing: the APK's
        // copy of it belongs to other code.
        match lock(&self.builds).shown() {
            Some(bundle) => bundle.file(key.as_ref()).map(|file| file.to_vec().into()),
            None => self.in_apk.get(key),
        }
    }

    fn iter(&self) -> Box<AssetsIter<'_>> {
        self.in_apk.iter()
    }

    fn csp_hashes(&self, html_path: &AssetKey) -> Box<dyn Iterator<Item = CspHash<'_>> + '_> {
        self.in_apk.csp_hashes(html_path)
    }
}

struct NoAssets;

impl<R: Runtime> Assets<R> for NoAssets {
    fn get(&self, _key: &AssetKey) -> Option<Cow<'_, [u8]>> {
        None
    }

    fn iter(&self) -> Box<AssetsIter<'_>> {
        Box::new(std::iter::empty())
    }

    fn csp_hashes(&self, _html_path: &AssetKey) -> Box<dyn Iterator<Item = CspHash<'_>> + '_> {
        Box::new(std::iter::empty())
    }
}

/// Makes the app show whichever build is chosen instead of only the APK's.
pub fn serve_from<R: Runtime>(context: &mut Context<R>) -> SharedBuilds {
    let in_apk = context.set_assets(Box::new(NoAssets));
    let info = in_apk
        .get(&AssetKey::from(BUILD_INFO))
        .and_then(|json| serde_json::from_slice(&json).ok())
        .unwrap_or_default();
    let builds = Arc::new(Mutex::new(Builds::new(info, Verifier::of_this_apk())));
    context.set_assets(Box::new(ShownAssets {
        in_apk,
        builds: builds.clone(),
    }));
    builds
}

/// A plugin, because those are set up before the window asks for its first file.
pub fn load_stored<R: Runtime>(builds: SharedBuilds) -> TauriPlugin<R> {
    Builder::new("builds")
        .setup(move |app, _| {
            // The cache is left out of Android's backup, and a build that is
            // cleared from it is downloaded again.
            if let Ok(cache) = app.path().app_cache_dir() {
                lock(&builds).load(cache.join("builds"));
            }
            Ok(())
        })
        .build()
}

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

#[tauri::command(async)]
pub fn build_status(builds: TheBuilds<'_>) -> Status {
    lock(builds.0).status()
}

#[tauri::command(async)]
pub fn confirm_build(builds: TheBuilds<'_>) -> Result<(), Rejected> {
    lock(builds.0).confirm()
}

#[tauri::command(async)]
pub fn install_update(builds: TheBuilds<'_>, signed: &str) -> Result<(), Rejected> {
    lock(builds.0).install(signed)
}

#[tauri::command(async)]
pub fn update_now(builds: TheBuilds<'_>, signed: &str) -> Result<(), Rejected> {
    lock(builds.0).update_now(signed)
}

#[tauri::command(async)]
pub fn start_preview(builds: TheBuilds<'_>, signed: &str) -> Result<(), Rejected> {
    lock(builds.0).start_preview(signed)
}

#[tauri::command(async)]
pub fn leave_preview(builds: TheBuilds<'_>) {
    lock(builds.0).leave_preview();
}

#[cfg(test)]
mod tests {
    use super::{Builds, bundle::Rejected, bundle::testing::Signer};

    fn builds(signer: &Signer, folder: &tempfile::TempDir) -> Builds {
        let mut builds = Builds::new(Signer::release(10), signer.verifier());
        builds.load(folder.path().to_owned());
        builds
    }

    #[test]
    fn shows_a_preview_until_it_is_left() {
        let (signer, folder) = (Signer::new(), tempfile::tempdir().unwrap());
        let mut builds = builds(&signer, &folder);

        builds
            .start_preview(&signer.sign(&Signer::preview(5, "fix-timer")))
            .unwrap();
        assert_eq!(builds.status().preview.as_deref(), Some("fix-timer"));
        assert_eq!(
            builds.shown().unwrap().info.preview.as_deref(),
            Some("fix-timer")
        );

        builds.leave_preview();
        assert_eq!(builds.status().preview, None);
        assert!(builds.shown().is_none());
    }

    #[test]
    fn tells_the_age_of_the_apk_and_not_of_the_update_it_shows() {
        let (signer, folder) = (Signer::new(), tempfile::tempdir().unwrap());
        builds(&signer, &folder)
            .install(&signer.sign(&Signer::release(20)))
            .unwrap();

        let status = builds(&signer, &folder).status();
        assert_eq!((status.apk_changed_at, status.newest_known), (10, 20));
    }

    #[test]
    fn an_accepted_update_shows_at_once_and_stays_when_it_starts() {
        let (signer, folder) = (Signer::new(), tempfile::tempdir().unwrap());
        let shown = |builds: &Builds| builds.shown().map(|bundle| bundle.info.built_at);

        let mut first_start = builds(&signer, &folder);
        first_start
            .update_now(&signer.sign(&Signer::release(20)))
            .unwrap();
        assert_eq!(shown(&first_start), Some(20));
        first_start.confirm().unwrap();
        assert_eq!(shown(&builds(&signer, &folder)), Some(20));
    }

    #[test]
    fn an_accepted_update_that_never_started_is_undone() {
        let (signer, folder) = (Signer::new(), tempfile::tempdir().unwrap());
        builds(&signer, &folder)
            .update_now(&signer.sign(&Signer::release(20)))
            .unwrap();

        assert!(builds(&signer, &folder).shown().is_none());
    }

    #[test]
    fn forgets_a_preview_when_the_app_starts_again() {
        let (signer, folder) = (Signer::new(), tempfile::tempdir().unwrap());
        builds(&signer, &folder)
            .start_preview(&signer.sign(&Signer::preview(20, "fix-timer")))
            .unwrap();

        assert!(builds(&signer, &folder).shown().is_none());
    }

    #[test]
    fn does_not_open_a_release_as_a_preview() {
        let (signer, folder) = (Signer::new(), tempfile::tempdir().unwrap());
        let result = builds(&signer, &folder).start_preview(&signer.sign(&Signer::release(20)));

        assert_eq!(result, Err(Rejected::WrongKind));
    }

    #[test]
    fn a_preview_that_starts_does_not_confirm_the_release_behind_it() {
        let (signer, folder) = (Signer::new(), tempfile::tempdir().unwrap());
        builds(&signer, &folder)
            .install(&signer.sign(&Signer::release(20)))
            .unwrap();

        let mut second_start = builds(&signer, &folder);
        second_start
            .start_preview(&signer.sign(&Signer::preview(30, "fix-timer")))
            .unwrap();
        second_start.confirm().unwrap();

        assert!(builds(&signer, &folder).shown().is_none());
    }
}
