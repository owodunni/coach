//! Connects the Kotlin that the web app calls directly, such as `ClockPlugin.kt` as `plugin:clock|show`.

use tauri::{
    Wry,
    plugin::{Builder, TauriPlugin},
};

pub fn connect(name: &'static str, class: &'static str) -> TauriPlugin<Wry> {
    Builder::new(name)
        .setup(move |_app, api| {
            api.register_android_plugin("com.owodunni.coach", class)?;
            Ok(())
        })
        .build()
}
