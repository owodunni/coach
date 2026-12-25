/**
 * Keeps a whole build in the browser, and starts the app from it. A newer build waits
 * until the app is closed, so that no page mixes two. `Offline.tla` models this: change
 * it with this.
 */

/** `server/deploy/offline-worker.ts` puts it in front of this code. */
declare const build: {
  /** Higher for a later build. */
  readonly number: number;
  /** The hash of what is at each path. */
  readonly files: Readonly<Record<string, string>>;
};
declare const self: ServiceWorkerGlobalScope;

const prefix = "build-";
const cacheName = `${prefix}${String(build.number)}`;

self.addEventListener("install", (event) => {
  event.waitUntil(download());
});

self.addEventListener("activate", (event) => {
  event.waitUntil(deleteOlderBuilds());
});

self.addEventListener("fetch", (event) => {
  const path = keptPath(event.request);
  if (path !== undefined) {
    event.respondWith(answer(path, event.request));
  }
});

async function download(): Promise<void> {
  const cache = await caches.open(cacheName);
  // During a deploy the server may have the files of another build, and it answers with
  // index.html for one that it lacks. The hash refuses both.
  await cache.addAll(
    Object.entries(build.files).map(
      ([path, integrity]) => new Request(path, { cache: "reload", integrity }),
    ),
  );
}

/** Not the newer ones: the next build may be downloading already. */
async function deleteOlderBuilds(): Promise<void> {
  const names = await caches.keys();
  await Promise.all(
    names
      .filter(
        (name) =>
          name.startsWith(prefix) &&
          Number(name.slice(prefix.length)) < build.number,
      )
      .map((name) => caches.delete(name)),
  );
}

function keptPath(request: Request): string | undefined {
  const { origin, pathname } = new URL(request.url);
  if (request.method !== "GET" || origin !== self.location.origin) {
    return undefined;
  }
  if (pathname in build.files) {
    return pathname;
  }
  // Every screen is index.html. The server has other pages: the library, files, and
  // open.html of a preview.
  const isScreen =
    request.mode === "navigate" && !/^\/(v1\/|open$)|\.\w+$/.test(pathname);
  return isScreen ? "/" : undefined;
}

async function answer(path: string, request: Request): Promise<Response> {
  const kept = await caches.match(path, { cacheName, ignoreVary: true });
  // The browser may have cleared it.
  return kept ?? fetch(request);
}
