import { isTauri } from "@tauri-apps/api/core";

/**
 * Lets the web app start without a network. The Android app has its own copy, which
 * this would hide from `builds.rs`.
 */
export function keepForOffline(): void {
  if (!isTauri() && !import.meta.env.DEV && "serviceWorker" in navigator) {
    // Refused in some private windows, which then need the network.
    navigator.serviceWorker
      .register("/offline-worker.js")
      .catch(() => undefined);
  }
}
