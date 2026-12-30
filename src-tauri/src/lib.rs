mod builds;
#[cfg(target_os = "android")]
mod phone;
mod saved;

/// # Panics
///
/// When Tauri cannot start the app.
#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let mut context = tauri::generate_context!();
    let builds = builds::assets::serve_from(&mut context);

    let app = tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_deep_link::init())
        .plugin(builds::assets::load_downloaded(builds.clone()))
        .plugin(saved::open_folder())
        .manage(builds)
        .invoke_handler(tauri::generate_handler![
            builds::build_status,
            builds::confirm_started,
            builds::install_update,
            builds::start_preview,
            builds::show_installed,
            saved::load_saved,
            saved::save,
        ]);
    #[cfg(target_os = "android")]
    let app = app
        .plugin(phone::connect("clock", "ClockPlugin"))
        .plugin(phone::connect("bars", "BarsPlugin"));
    app.run(context)
        .expect("error while running tauri application");
}
