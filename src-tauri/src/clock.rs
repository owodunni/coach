//! Hands the clock to Android: `ClockPlugin.kt` shows it in a notification and plays
//! its cues. Rust does not look at what it passes on, so that the web app can
//! change it. `src/Clock/Phone.tla` models the order they can happen in.

use serde::Serialize;
use serde_json::Value;
use tauri::{
    Manager, Runtime, State,
    ipc::{Channel, CommandArg, CommandItem, InvokeError},
    plugin::{Builder, PluginApi, TauriPlugin},
};

#[cfg(target_os = "android")]
use tauri::plugin::mobile::PluginInvokeError;

#[cfg(target_os = "android")]
type Handle = tauri::plugin::PluginHandle<tauri::Wry>;
/// A computer has no notification for the clock, and the web app asks for none.
#[cfg(not(target_os = "android"))]
type Handle = ();

pub struct Phone(Handle);

impl Phone {
    #[cfg(target_os = "android")]
    fn connect(api: &PluginApi<tauri::Wry, ()>) -> Result<Self, PluginInvokeError> {
        api.register_android_plugin("com.owodunni.coach", "ClockPlugin")
            .map(Self)
    }

    #[cfg(not(target_os = "android"))]
    fn connect(_api: &PluginApi<tauri::Wry, ()>) -> Result<Self, std::convert::Infallible> {
        Ok(Self(()))
    }

    #[cfg(target_os = "android")]
    fn run(&self, command: &str, arguments: impl Serialize) -> Result<(), String> {
        self.0
            .run_mobile_plugin(command, arguments)
            .map_err(|error| error.to_string())
    }

    #[cfg(not(target_os = "android"))]
    fn run(&self, command: &str, _arguments: impl Serialize) -> Result<(), String> {
        let () = self.0;
        Err(format!("Only a phone can {command}."))
    }
}

pub fn connect_phone() -> TauriPlugin<tauri::Wry> {
    Builder::new("clock")
        .setup(|app, api| {
            app.manage(Phone::connect(&api)?);
            Ok(())
        })
        .build()
}

/// Unlike `State` it is `Copy`; see `TheBuilds` in `builds.rs`.
#[derive(Clone, Copy)]
pub struct ThePhone<'a>(&'a Phone);

impl<'a, R: Runtime> CommandArg<'a, R> for ThePhone<'a> {
    fn from_command(command: CommandItem<'a, R>) -> Result<Self, InvokeError> {
        State::from_command(command).map(|state: State<'a, Phone>| Self(state.inner()))
    }
}

/// Without a clock, the phone stops the one it has.
#[tauri::command(async)]
pub fn show_clock(phone: ThePhone<'_>, clock: Option<Value>) -> Result<(), String> {
    match clock {
        Some(clock) => phone.0.run("show", clock),
        None => phone.0.run("stop", Value::Null),
    }
}

#[tauri::command(async)]
pub fn play_tone(phone: ThePhone<'_>, tone: Value) -> Result<(), String> {
    phone.0.run("play", tone)
}

#[derive(Serialize)]
struct Listener {
    presses: Channel<Value>,
}

#[tauri::command(async)]
pub fn listen_to_clock(phone: ThePhone<'_>, presses: Channel<Value>) -> Result<(), String> {
    phone.0.run("listen", Listener { presses })
}
