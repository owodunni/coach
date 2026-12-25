import { isTauri } from "@tauri-apps/api/core";
import type { Ports } from "../Main.elm";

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
  const tellWhenDownloaded = (): void => {
    const { installing } = registration;
    installing?.addEventListener("statechange", () => {
      // The first worker there is has no older build to replace.
      if (installing.state === "installed" && registration.active !== null) {
        tell();
      }
    });
  };
  const tell = (): void => {
    ports.buildNotices.send({ kind: "waitsForRestart", preview: null });
  };

  ports.acceptUpdate.subscribe(() => {
    restart(registration);
  });
  registration.addEventListener("updatefound", tellWhenDownloaded);
  tellWhenDownloaded();
  if (registration.waiting !== null) {
    tell();
  }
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
  // `worker.ts` waits for it.
  waiting.postMessage("restart");
}
