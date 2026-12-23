//! What the web app saves on the phone, as one text file for each name. The web app
//! chooses the names, so that saving something new does not need a new APK.

use std::{
    fs, io,
    path::PathBuf,
    sync::{Mutex, PoisonError},
};

use serde::Serialize;
use tauri::{
    Manager, Runtime, State,
    ipc::{CommandArg, CommandItem, InvokeError},
    plugin::{Builder, TauriPlugin},
};

pub struct Saved {
    folder: PathBuf,
    /// Held while writing, because two writes would use the same temporary file.
    writing: Mutex<()>,
}

#[derive(Debug, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub enum NotSaved {
    BadName,
    NoStorage,
}

impl Saved {
    pub fn new(folder: PathBuf) -> Self {
        Self {
            folder,
            writing: Mutex::new(()),
        }
    }

    /// Nothing when it was never saved. A file that cannot be read is an error, so
    /// that nobody takes it for an empty one and saves over it.
    fn load(&self, name: &str) -> Result<Option<String>, NotSaved> {
        match fs::read_to_string(self.path(name)?) {
            Ok(text) => Ok(Some(text)),
            Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(None),
            Err(_) => Err(NotSaved::NoStorage),
        }
    }

    /// Replaces the file at once, so that a phone that dies leaves the old one.
    fn save(&self, name: &str, text: &str) -> Result<(), NotSaved> {
        let path = self.path(name)?;
        let _writing = self.writing.lock().unwrap_or_else(PoisonError::into_inner);
        let new = path.with_extension("new");
        write_through(&self.folder, &new, text)
            .and_then(|()| fs::rename(new, path))
            .map_err(|_| NotSaved::NoStorage)
    }

    fn path(&self, name: &str) -> Result<PathBuf, NotSaved> {
        let is_plain = |character: char| character.is_ascii_lowercase() || character == '-';
        if name.is_empty() || name.len() > 40 || !name.chars().all(is_plain) {
            return Err(NotSaved::BadName);
        }
        Ok(self.folder.join(name).with_extension("json"))
    }
}

fn write_through(folder: &PathBuf, file: &PathBuf, text: &str) -> io::Result<()> {
    use io::Write;

    fs::create_dir_all(folder)?;
    let mut file = fs::File::create(file)?;
    file.write_all(text.as_bytes())?;
    file.sync_all()
}

/// A plugin, because those are ready before the web app starts and asks for its files.
pub fn open_folder<R: Runtime>() -> TauriPlugin<R> {
    Builder::new("saved")
        .setup(|app, _| {
            // On Android this is `getFilesDir`, which Google backs up for the owner.
            let folder = app.path().app_data_dir()?.join("files").join("saved");
            app.manage(Saved::new(folder));
            Ok(())
        })
        .build()
}

/// Unlike `State` it is `Copy`; see `TheBuilds` in `builds.rs`.
#[derive(Clone, Copy)]
pub struct TheSaved<'a>(&'a Saved);

impl<'a, R: Runtime> CommandArg<'a, R> for TheSaved<'a> {
    fn from_command(command: CommandItem<'a, R>) -> Result<Self, InvokeError> {
        State::from_command(command).map(|state: State<'a, Saved>| Self(state.inner()))
    }
}

#[tauri::command(async)]
pub fn load_saved(saved: TheSaved<'_>, name: &str) -> Result<Option<String>, NotSaved> {
    saved.0.load(name)
}

#[tauri::command(async)]
pub fn save(saved: TheSaved<'_>, name: &str, text: &str) -> Result<(), NotSaved> {
    saved.0.save(name, text)
}

#[cfg(test)]
mod tests {
    use std::fs;

    use super::{NotSaved, Saved};

    #[test]
    fn loads_what_was_saved_last_also_after_a_restart() {
        let phone = tempfile::tempdir().unwrap();
        let folder = phone.path().join("files/saved");
        let saved = Saved::new(folder.clone());
        assert_eq!(saved.load("own"), Ok(None));

        saved.save("own", "first").unwrap();
        saved.save("own", "ändrad").unwrap();
        saved.save("library", "other").unwrap();

        assert_eq!(
            Saved::new(folder).load("own"),
            Ok(Some("ändrad".to_owned()))
        );
    }

    #[test]
    fn keeps_the_old_file_when_saving_was_cut_off() {
        let phone = tempfile::tempdir().unwrap();
        let saved = Saved::new(phone.path().to_owned());
        saved.save("own", "whole").unwrap();
        fs::write(phone.path().join("own.new"), "ha").unwrap();

        assert_eq!(saved.load("own"), Ok(Some("whole".to_owned())));
        saved.save("own", "newer").unwrap();
        assert_eq!(saved.load("own"), Ok(Some("newer".to_owned())));
    }

    #[test]
    fn does_not_take_a_damaged_file_for_a_missing_one() {
        let phone = tempfile::tempdir().unwrap();
        fs::write(phone.path().join("own.json"), [0xff, 0xfe]).unwrap();

        assert_eq!(
            Saved::new(phone.path().to_owned()).load("own"),
            Err(NotSaved::NoStorage)
        );
    }

    #[test]
    fn stays_in_its_folder() {
        let phone = tempfile::tempdir().unwrap();
        let saved = Saved::new(phone.path().join("saved"));
        for name in ["", "../own", "a/b", "own.json", "Own", &"a".repeat(41)] {
            assert_eq!(saved.save(name, "text"), Err(NotSaved::BadName));
            assert_eq!(saved.load(name), Err(NotSaved::BadName));
        }
    }
}
