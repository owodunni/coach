import { isTauri } from "@tauri-apps/api/core";
import { hc } from "hono/client";
import type { Api } from "../../server/api.ts";
import type { Changes } from "../../server/library/repository.ts";
import { serverAddress } from "../Builds/updates.ts";
import type { Ports, Saved } from "../Main.elm";
import { onComeBack } from "../comeBack.ts";
import { call } from "../native.ts";
import { catchUp, type Known } from "./changes.ts";

/** The library as it was downloaded, and where from: a preview has its own. */
interface Download extends Known {
  readonly from: string;
}

/** Without a number when it was saved before the server numbered its changes. */
type SavedDownload = Pick<Download, "from" | "library"> & Partial<Known>;

const nothingOwn = { lastId: 0, exercises: [], blocks: [], workouts: [] };

/** What was saved before, for the app to start with. */
export async function loadSaved(): Promise<Saved> {
  const [
    library,
    own,
    choices,
    history,
    results,
    filter,
    preferences,
    explained,
  ] = await Promise.all([
    serverAddress()
      .catch(() => null)
      .then(loadLibrary),
    loadOr("own", nothingOwn),
    load("choices").catch(() => null),
    loadOr("history", []),
    loadOr("results", []),
    load("filter").catch(() => null),
    load("preferences").catch(() => null),
    load("explained").catch(() => null),
  ]);
  return {
    library,
    own,
    choices,
    history,
    results,
    filter,
    preferences,
    explained,
  };
}

export function connectStorage(ports: Ports): void {
  // One after the other: of two taps on the filter, the last has to be what stays.
  // `Workouts/Results.tla` models this.
  let saving = Promise.resolve();
  ports.save.subscribe(({ name, content }) => {
    saving = saving
      .then(() => save(name, JSON.stringify(content)))
      .catch(() => {
        // Everything else can be downloaded or chosen again.
        if (["own", "history", "results"].includes(name)) {
          ports.saveFailures.send(null);
        }
      });
  });
  void downloadLibrary(ports);
  onComeBack(() => {
    void downloadLibrary(ports);
  });
}

let downloading = new AbortController();

/**
 * Asks for what changed since the library that was saved. Without a network, or a server that
 * has one, the app keeps what it has. Who comes back starts over: `Sync.tla` models this.
 */
async function downloadLibrary(ports: Ports): Promise<void> {
  downloading.abort();
  const { signal } = (downloading = new AbortController());
  try {
    const from = await serverAddress();
    if (from === null) {
      return;
    }
    const known = await catchUp(await loadLibrary(from), async (query) => {
      const response: Response = await hc<Api>(from).v1.changes.$get(
        { query },
        { init: { signal } },
      );
      if (!response.ok) {
        throw new Error(`The server answered ${String(response.status)}.`);
      }
      return (await response.json()) as Changes;
    });
    if (known !== null && !signal.aborted) {
      ports.libraryDownloads.send({ from, ...known } satisfies Download);
    }
  } catch {
    return;
  }
}

/** Null for another server: a preview has a library of its own. */
async function loadLibrary(from: string | null): Promise<SavedDownload | null> {
  const saved = (await load("library").catch(
    () => null,
  )) as SavedDownload | null;
  return saved?.from === from ? saved : null;
}

/** Null when it cannot be read, so that Elm does not save over it. */
async function loadOr(name: string, nothing: unknown): Promise<unknown> {
  return load(name).then(
    (saved) => saved ?? nothing,
    () => null,
  );
}

async function load(name: string): Promise<unknown> {
  const text = isTauri()
    ? await call("load_saved", { name })
    : localStorage.getItem(browserKey(name));
  return text === null ? null : (JSON.parse(text) as unknown);
}

async function save(name: string, text: string): Promise<void> {
  if (isTauri()) {
    await call("save", { name, text });
  } else {
    localStorage.setItem(browserKey(name), text);
  }
}

function browserKey(name: string): string {
  return `saved-${name}`;
}
