mod builds;

/// # Panics
///
/// When Tauri cannot start the app.
#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let mut context = tauri::generate_context!();
    let builds = builds::serve_from(&mut context);

    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_deep_link::init())
        .plugin(builds::load_stored(builds.clone()))
        .manage(builds)
        .invoke_handler(tauri::generate_handler![
            builds::build_status,
            builds::confirm_build,
            builds::install_update,
            builds::update_now,
            builds::start_preview,
            builds::leave_preview,
        ])
        .run(context)
        .expect("error while running tauri application");
}
