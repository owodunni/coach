// Without this, a release on Windows also opens a console window.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

fn main() {
    coach_lib::run();
}
