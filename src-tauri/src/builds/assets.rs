//! Makes Tauri show the web app that `Builds` chose. By itself, it only shows the one
//! bundled into the APK.

use std::borrow::Cow;

use tauri::{
    Assets, Context, Manager, Runtime,
    plugin::{Builder, TauriPlugin},
    utils::assets::{AssetKey, AssetsIter, CspHash},
};

use super::{
    Builds, SharedBuilds,
    bundle::{BUILD_INFO, BuildInfo, Verifier},
    lock,
};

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

/// Holds the place of the APK's assets while they are wrapped.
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

pub fn serve_from<R: Runtime>(context: &mut Context<R>) -> SharedBuilds {
    let in_apk = context.set_assets(Box::new(NoAssets));
    let mut apk: BuildInfo = in_apk
        .get(&AssetKey::from(BUILD_INFO))
        .and_then(|json| serde_json::from_slice(&json).ok())
        .unwrap_or_default();
    // Compiled into release APKs only: they never update from a pull request.
    if !cfg!(debug_assertions) {
        apk.preview = None;
    }
    let builds = SharedBuilds::new(Builds::new(apk, Verifier::of_this_apk()).into());
    context.set_assets(Box::new(ShownAssets {
        in_apk,
        builds: builds.clone(),
    }));
    builds
}

/// A plugin, because those are set up before the window asks for its first file.
pub fn load_downloaded<R: Runtime>(builds: SharedBuilds) -> TauriPlugin<R> {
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
