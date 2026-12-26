import { invoke, isTauri } from "@tauri-apps/api/core";
import { hc } from "hono/client";
import type { Api } from "../../server/api.ts";
import { serverAddress } from "../Builds/updates.ts";
import type { Ports, Saved } from "../Main.elm";
import { onComeBack } from "../comeBack.ts";

/** The library as it was downloaded, and where from: a preview has its own. */
interface Download {
  readonly from: string;
  readonly library: unknown;
}

const nothingOwn = { lastId: 0, exercises: [], blocks: [], workouts: [] };

/** What was saved before, for the app to start with. */
export async function loadSaved(): Promise<Saved> {
  const [address, library, own, choices, history, results, filter] =
    await Promise.all([
      serverAddress().catch(() => null),
      load("library").catch(() => null),
      loadOr("own", nothingOwn),
      load("choices").catch(() => null),
      loadOr("history", []),
      loadOr("results", []),
      load("filter").catch(() => null),
    ]);
  return {
    library: (library as Download | null)?.from === address ? library : null,
    own,
    choices,
    history,
    results,
    filter,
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

/** Without a network, or a server that has one, the app keeps what it has. */
async function downloadLibrary(ports: Ports): Promise<void> {
  try {
    const from = await serverAddress();
    if (from === null) {
      return;
    }
    // The browser sends the ETag, and answers from its cache when nothing changed.
    const response: Response = await hc<Api>(from).v1.library.$get(
      {},
      { init: { cache: "no-cache" } },
    );
    if (response.ok) {
      const library = (await response.json()) as unknown;
      ports.libraryDownloads.send({ from, library } satisfies Download);
    }
  } catch {
    return;
  }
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
    ? await invoke<string | null>("load_saved", { name })
    : localStorage.getItem(browserKey(name));
  return text === null ? null : (JSON.parse(text) as unknown);
}

async function save(name: string, text: string): Promise<void> {
  if (isTauri()) {
    await invoke("save", { name, text });
  } else {
    localStorage.setItem(browserKey(name), text);
  }
}

function browserKey(name: string): string {
  return `saved-${name}`;
}
