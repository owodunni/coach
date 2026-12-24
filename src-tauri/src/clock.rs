//! Connects `ClockPlugin.kt`, which the web app calls directly, as `plugin:clock|show`.

use tauri::{
    Wry,
    plugin::{Builder, TauriPlugin},
};

pub fn connect_phone() -> TauriPlugin<Wry> {
    let plugin = Builder::new("clock");
    #[cfg(target_os = "android")]
    let plugin = plugin.setup(|_app, api| {
        api.register_android_plugin("com.owodunni.coach", "ClockPlugin")?;
        Ok(())
    });
    plugin.build()
}
