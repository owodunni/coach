use tauri_build::{Attributes, DefaultPermissionRule, InlinedPlugin};

fn main() {
    let clock = InlinedPlugin::new()
        .commands(&["show", "stop", "play", "listen"])
        .default_permission(DefaultPermissionRule::AllowAllCommands);
    tauri_build::try_build(Attributes::new().plugin("clock", clock))
        .expect("error while building the app");
}
