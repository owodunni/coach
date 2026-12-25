import { isTauri } from "@tauri-apps/api/core";
import type { Ports } from "../Main.elm";
import { onComeBack } from "../comeBack.ts";

/**
 * Lets the web app start without a network. The Android app has its own copy, which
 * this would hide from `builds.rs`.
 */
export function keepForOffline(ports: Ports): void {
  if (!isTauri() && !import.meta.env.DEV && "serviceWorker" in navigator) {
    navigator.serviceWorker
      .register("/offline-worker.js")
      .then((registration) => {
        offerRestart(ports, registration);
      })
      // Refused in some private windows, which then need the network.
      .catch(() => undefined);
  }
}

/** `offline/Offline.tla` models this: change it with this. */
function offerRestart(
  ports: Ports,
  registration: ServiceWorkerRegistration,
): void {
  const tellIfWaiting = (): void => {
    // The first worker there is has no older build to replace.
    if (registration.waiting !== null && registration.active !== null) {
      ports.buildNotices.send({ kind: "waitsForRestart", preview: null });
    }
  };
  const followInstall = (): void => {
    registration.installing?.addEventListener("statechange", tellIfWaiting);
  };

  ports.acceptUpdate.subscribe(() => {
    restart(registration);
  });
  registration.addEventListener("updatefound", followInstall);
  followInstall();
  tellIfWaiting();
  onComeBack(() => {
    registration.update().catch(() => undefined);
  });
}

/** Other tabs go on with the build they have loaded. */
function restart({ waiting }: ServiceWorkerRegistration): void {
  if (waiting === null) {
    // Another tab has restarted already.
    location.reload();
    return;
  }
  waiting.addEventListener("statechange", () => {
    if (waiting.state === "activated") {
      location.reload();
    }
  });
  waiting.postMessage("restart");
}
