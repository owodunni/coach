use std::{fs, path::PathBuf};

use super::bundle::{BuildInfo, Bundle, Rejected, Verifier};

/// The builds downloaded to replace the one in the APK. A new one is on trial at the next
/// start: it replaces the current one when it says that it started, and is
/// dropped for good when the start after that finds it never did.
pub struct Store {
    folder: PathBuf,
    in_apk: BuildInfo,
    on_trial: bool,
}

impl Store {
    pub fn new(folder: PathBuf, in_apk: BuildInfo) -> Self {
        Self {
            folder,
            in_apk,
            on_trial: false,
        }
    }

    /// The build to show, or nothing for the one in the APK.
    pub fn start(&mut self, verifier: &Verifier) -> Option<Bundle> {
        if self.trial_marker().exists() {
            self.drop_failed(verifier);
        }
        if let Some(candidate) = self.usable(&self.candidate(), verifier)
            // Without the marker a build that never starts would be tried forever.
            && fs::write(self.trial_marker(), "").is_ok()
        {
            self.on_trial = true;
            return Some(candidate);
        }
        self.usable(&self.current(), verifier)
    }

    pub fn confirm(&mut self) -> Result<(), Rejected> {
        if self.on_trial {
            fs::rename(self.candidate(), self.current()).map_err(|_| Rejected::NoStorage)?;
            fs::remove_file(self.trial_marker()).map_err(|_| Rejected::NoStorage)?;
            self.on_trial = false;
        }
        Ok(())
    }

    pub fn install(&mut self, signed: &str, verifier: &Verifier) -> Result<(), Rejected> {
        if self.on_trial {
            return Err(Rejected::NotConfirmed);
        }
        let bundle = verifier.open(signed)?;
        if bundle.info.preview != self.in_apk.preview {
            return Err(Rejected::WrongKind);
        }
        if bundle.info.built_at <= self.newest_known(verifier) {
            return Err(Rejected::NotNewer);
        }
        let unfinished = self.folder.join("unfinished");
        fs::create_dir_all(&self.folder)
            .and_then(|()| fs::write(&unfinished, signed))
            .and_then(|()| fs::rename(&unfinished, self.candidate()))
            .map_err(|_| Rejected::NoStorage)
    }

    /// Only something newer than this is worth downloading. Counts builds that
    /// failed, so that they do not come back.
    pub fn newest_known(&self, verifier: &Verifier) -> u64 {
        let failed = fs::read_to_string(self.failed())
            .ok()
            .and_then(|built_at| built_at.parse().ok());
        [self.current(), self.candidate()]
            .iter()
            .filter_map(|file| self.usable(file, verifier))
            .map(|bundle| bundle.info.built_at)
            .chain(failed)
            .fold(self.in_apk.built_at, u64::max)
    }

    fn drop_failed(&self, verifier: &Verifier) {
        if let Some(candidate) = self.usable(&self.candidate(), verifier) {
            let _ = fs::write(self.failed(), candidate.info.built_at.to_string());
        }
        let _ = fs::remove_file(self.candidate());
        let _ = fs::remove_file(self.trial_marker());
    }

    /// Checked at every start: a new APK can be newer than what was downloaded,
    /// be of another preview, or have another key.
    fn usable(&self, file: &PathBuf, verifier: &Verifier) -> Option<Bundle> {
        let bundle = verifier.open(&fs::read_to_string(file).ok()?).ok()?;
        (bundle.info.preview == self.in_apk.preview && bundle.info.built_at > self.in_apk.built_at)
            .then_some(bundle)
    }

    fn current(&self) -> PathBuf {
        self.folder.join("current.json")
    }

    fn candidate(&self) -> PathBuf {
        self.folder.join("candidate.json")
    }

    fn trial_marker(&self) -> PathBuf {
        self.folder.join("candidate.started")
    }

    fn failed(&self) -> PathBuf {
        self.folder.join("failed")
    }
}

#[cfg(test)]
mod tests {
    use tempfile::TempDir;

    use super::{
        super::bundle::{BuildInfo, Rejected, testing::Signer},
        Store,
    };

    const IN_APK: u64 = 10;

    struct Phone {
        signer: Signer,
        folder: TempDir,
    }

    impl Phone {
        fn new() -> Self {
            Self {
                signer: Signer::new(),
                folder: tempfile::tempdir().unwrap(),
            }
        }

        fn start(&self) -> (Store, Option<u64>) {
            self.start_with_apk(&Signer::release(IN_APK))
        }

        fn start_with_apk(&self, in_apk: &BuildInfo) -> (Store, Option<u64>) {
            let mut store = Store::new(self.folder.path().join("builds"), in_apk.clone());
            let shown = store.start(&self.signer.verifier());
            (store, shown.map(|bundle| bundle.info.built_at))
        }

        fn install(&self, store: &mut Store, built_at: u64) -> Result<(), Rejected> {
            store.install(
                &self.signer.sign(&Signer::release(built_at)),
                &self.signer.verifier(),
            )
        }
    }

    #[test]
    fn shows_an_update_from_the_next_start_and_keeps_it() {
        let phone = Phone::new();
        let (mut store, shown) = phone.start();
        assert_eq!(shown, None);
        phone.install(&mut store, 20).unwrap();

        let (mut store, shown) = phone.start();
        assert_eq!(shown, Some(20));
        store.confirm().unwrap();

        assert_eq!(phone.start().1, Some(20));
    }

    #[test]
    fn goes_back_from_an_update_that_never_started() {
        let phone = Phone::new();
        phone.install(&mut phone.start().0, 20).unwrap();
        phone.start().0.confirm().unwrap();
        phone.install(&mut phone.start().0, 30).unwrap();
        assert_eq!(phone.start().1, Some(30));

        let (mut store, shown) = phone.start();
        assert_eq!(shown, Some(20));
        assert_eq!(phone.install(&mut store, 30), Err(Rejected::NotNewer));
        phone.install(&mut store, 40).unwrap();
        assert_eq!(phone.start().1, Some(40));
    }

    #[test]
    fn prefers_a_newer_apk() {
        let phone = Phone::new();
        phone.install(&mut phone.start().0, 20).unwrap();
        phone.start().0.confirm().unwrap();

        assert_eq!(phone.start_with_apk(&Signer::release(30)).1, None);
    }

    #[test]
    fn refuses_older_builds_and_previews() {
        let phone = Phone::new();
        let (mut store, _) = phone.start();

        assert_eq!(phone.install(&mut store, IN_APK), Err(Rejected::NotNewer));
        assert_eq!(
            store.install(
                &phone.signer.sign(&Signer::preview(20, "fix-timer")),
                &phone.signer.verifier()
            ),
            Err(Rejected::WrongKind)
        );
    }

    #[test]
    fn the_apk_of_a_preview_takes_only_builds_of_that_preview() {
        let phone = Phone::new();
        let (mut store, _) = phone.start_with_apk(&Signer::preview(IN_APK, "fix-timer"));
        let mut install =
            |info: &BuildInfo| store.install(&phone.signer.sign(info), &phone.signer.verifier());

        assert_eq!(install(&Signer::release(20)), Err(Rejected::WrongKind));
        assert_eq!(
            install(&Signer::preview(20, "other")),
            Err(Rejected::WrongKind)
        );
        assert_eq!(install(&Signer::preview(20, "fix-timer")), Ok(()));
    }

    #[test]
    fn the_apk_of_another_preview_drops_what_was_downloaded() {
        let phone = Phone::new();
        let first = Signer::preview(IN_APK, "fix-timer");
        phone
            .start_with_apk(&first)
            .0
            .install(
                &phone.signer.sign(&Signer::preview(20, "fix-timer")),
                &phone.signer.verifier(),
            )
            .unwrap();

        assert_eq!(phone.start_with_apk(&Signer::preview(15, "other")).1, None);
        assert_eq!(phone.start_with_apk(&first).1, Some(20));
    }

    #[test]
    fn an_update_must_start_before_it_can_install_another() {
        let phone = Phone::new();
        phone.install(&mut phone.start().0, 20).unwrap();
        let (mut store, _) = phone.start();

        assert_eq!(phone.install(&mut store, 30), Err(Rejected::NotConfirmed));
    }
}
