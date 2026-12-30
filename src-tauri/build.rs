use tauri_build::{Attributes, DefaultPermissionRule, InlinedPlugin};

fn main() {
    let plugin = |commands| {
        InlinedPlugin::new()
            .commands(commands)
            .default_permission(DefaultPermissionRule::AllowAllCommands)
    };
    let attributes = Attributes::new()
        .plugin("clock", plugin(&["show", "stop", "play", "listen"]))
        .plugin("bars", plugin(&["wear", "hide"]));
    tauri_build::try_build(attributes).expect("error while building the app");
}
