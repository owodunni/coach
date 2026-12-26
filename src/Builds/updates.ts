import { invoke, isTauri } from "@tauri-apps/api/core";
import { getCurrent, onOpenUrl } from "@tauri-apps/plugin-deep-link";
import type { BuildInfo, Ports } from "../Main.elm";
import { onComeBack } from "../comeBack.ts";

/** `Status` in `src-tauri/src/builds.rs`. */
interface Status {
  readonly apk: BuildInfo;
  readonly followsMain: boolean;
  readonly newestBuildSeen: number;
  readonly preview: string | null;
}

/** `build.json`, as `vite.config.ts` writes it. Rust leaves out the branch. */
interface WebAppInfo extends BuildInfo {
  readonly branch: string | null;
}

/** `cloudflare.config.ts` serves main here, and each preview at a subdomain. */
const site = "https://coach.jardoole.xyz";

function addressOf(preview: string): string {
  return `https://${preview}.coach.jardoole.xyz`;
}

/**
 * GitHub's API, which a web page may read. It may not read the APKs themselves,
 * which Notice.elm links to.
 */
const releases = "https://api.github.com/repos/owodunni/coach/releases/tags";

const handledLinkKey = "handledPreviewLink";

/** Every preview has the same storage as Coach itself, so each can list the others. */
const openedPreviewsKey = "openedPreviews";

/**
 * Where the library comes from: the Worker beside this web app. Null for an APK built on
 * a computer, which keeps the library of its code.
 */
export async function serverAddress(): Promise<string | null> {
  // In the app, the web app does not come from the server it belongs to.
  if (!isTauri() || import.meta.env.DEV) {
    return location.origin;
  }
  const { preview } = await downloadInfo(location.origin);
  if (preview !== null) {
    return addressOf(preview);
  }
  const { followsMain } = await invoke<Status>("build_status");
  return followsMain ? site : null;
}

/** For the settings. The dev server has no `build.json`. */
export async function tellRunningBuilds(ports: Ports): Promise<void> {
  if (import.meta.env.DEV) {
    return;
  }
  const webApp = await downloadInfo(location.origin);
  const status = isTauri() ? await invoke<Status>("build_status") : null;
  const { preview: name, branch } = webApp;
  ports.runningBuilds.send({
    webApp,
    apk: status?.apk ?? null,
    preview:
      name === null || branch === null
        ? null
        : { name, branch, canBeLeft: (status?.preview ?? null) !== null },
    otherPreviews: openedPreviews().filter((opened) => opened !== name),
  });
}

function openedPreviews(): string[] {
  return JSON.parse(
    localStorage.getItem(openedPreviewsKey) ?? "[]",
  ) as string[];
}

function rememberPreview(preview: string): void {
  saveOpenedPreviews([
    preview,
    ...openedPreviews().filter((opened) => opened !== preview),
  ]);
}

function saveOpenedPreviews(previews: string[]): void {
  localStorage.setItem(openedPreviewsKey, JSON.stringify(previews));
}

export function keepUpToDate(ports: Ports): void {
  // `tauri dev` shows the code on the computer, which no update should replace.
  if (isTauri() && !import.meta.env.DEV) {
    void start(ports);
  }
}

/** `Updates.tla` models the order of what happens here: change it with this. */
async function start(ports: Ports): Promise<void> {
  // Replacing the page waits for this. Before its start is confirmed, that would
  // confirm or undo the wrong build.
  const confirmed: Promise<Status> = confirmStarted((link) => {
    void openLink(ports, link, confirmed);
  });
  ports.closePreview.subscribe(() => {
    // Only an installed build can be undone, so a preview may be left even when
    // confirming failed.
    void confirmed
      .catch(() => null)
      .then(() => replacePage(showInstalled, startAtToday));
  });
  ports.openPreview.subscribe((preview) => {
    void openPreview(ports, preview, confirmed);
  });
  ports.forgetPreview.subscribe((preview) => {
    saveOpenedPreviews(openedPreviews().filter((opened) => opened !== preview));
    void tellRunningBuilds(ports);
  });
  const status = await confirmed;

  const apkPreview = status.apk.preview;
  if (apkPreview !== null) {
    ports.acceptUpdate.subscribe(() => {
      void openBuild(ports, apkPreview, async (signed) => {
        await replacePage(async () => {
          await invoke("install_update", { signed });
          await showInstalled();
        }, startAtSameScreen);
      });
    });
  }

  // The app still has the link it was opened with after showing the preview.
  const link = (await getCurrent())?.[0];
  if (link !== undefined && link !== sessionStorage.getItem(handledLinkKey)) {
    await openLink(ports, link, confirmed);
  } else if (status.preview !== null) {
    return;
  } else if (apkPreview !== null) {
    lookUntilFound(() => offerUpdate(ports, status, apkPreview));
  } else if (status.followsMain) {
    let knowsAboutNewApp = false;
    lookUntilFound(async () => {
      // One notice at a time. After the restart it can still tell about a new APK.
      if (await installNewestRelease(status).catch(() => false)) {
        ports.acceptUpdate.subscribe(() => {
          void replacePage(showInstalled, startAtSameScreen);
        });
        ports.buildNotices.send({ kind: "waitsForRestart", preview: null });
        return true;
      }
      // Only once, because the person may have closed it.
      knowsAboutNewApp ||= await tellAboutNewApp(ports, status);
      return false;
    });
  }
}

/** Nothing may be installed while the restart starts what was found. */
function lookUntilFound(look: () => Promise<boolean>): void {
  let isLookingOrFound = false;
  const lookAgain = async (): Promise<void> => {
    if (!isLookingOrFound) {
      isLookingOrFound = true;
      isLookingOrFound = await look().catch(() => false);
    }
  };
  onComeBack(() => {
    void lookAgain();
  });
  void lookAgain();
}

async function confirmStarted(
  onLink: (link: string | undefined) => void,
): Promise<Status> {
  await onOpenUrl((links) => {
    onLink(links[0]);
  });
  const status = await invoke<Status>("build_status");
  // Only now, so that a build that does not get this far is undone.
  await invoke("confirm_started");
  return status;
}

async function openLink(
  ports: Ports,
  link: string | undefined,
  confirmed: Promise<unknown>,
): Promise<void> {
  // Any web page can open such a link, so it can only name a preview.
  const preview = /^coach:\/\/preview\/([a-z0-9-]{1,40})$/.exec(
    link ?? "",
  )?.[1];
  if (link === undefined || preview === undefined) {
    return;
  }
  sessionStorage.setItem(handledLinkKey, link);
  await openPreview(ports, preview, confirmed);
}

async function openPreview(
  ports: Ports,
  preview: string,
  confirmed: Promise<unknown>,
): Promise<void> {
  await openBuild(ports, preview, async (signed) => {
    await confirmed;
    await replacePage(async () => {
      await invoke("start_preview", { signed });
      rememberPreview(preview);
    }, startAtToday);
  });
}

async function openBuild(
  ports: Ports,
  preview: string,
  show: (signed: string) => Promise<void>,
): Promise<void> {
  ports.buildNotices.send({ kind: "openingPreview", preview });
  try {
    await show(await downloadBundleAsBase64(addressOf(preview)));
  } catch (error) {
    if (error === "needsNewApp") {
      const apk = (await hasNoApk(preview)) ? null : preview;
      ports.buildNotices.send({ kind: "needsNewApp", preview: apk });
    } else {
      ports.buildNotices.send({ kind: "previewFailed", preview });
    }
  }
}

/**
 * A preview only gets an APK when it changes the native code. Without one, the
 * newest release can show it.
 */
async function hasNoApk(preview: string): Promise<boolean> {
  try {
    const response = await fetch(`${releases}/previews`);
    const { assets } = (await response.json()) as {
      readonly assets: readonly { readonly name: string }[];
    };
    return !assets.some(({ name }) => name === `coach-${preview}.apk`);
  } catch {
    return false;
  }
}

/** Asks first, so that what someone is testing never changes under them. */
async function offerUpdate(
  ports: Ports,
  status: Status,
  preview: string,
): Promise<boolean> {
  const newest = await downloadInfo(addressOf(preview));
  if (newest.builtAt <= status.newestBuildSeen) {
    return false;
  }
  const kind =
    newest.nativeChangedAt > status.apk.nativeChangedAt
      ? "needsNewApp"
      : "updateReady";
  ports.buildNotices.send({ kind, preview });
  return true;
}

/** Whether it did. An APK too old for the newest build keeps the one it has. */
async function installNewestRelease(status: Status): Promise<boolean> {
  const newest = await downloadInfo(site);
  if (
    newest.builtAt <= status.newestBuildSeen ||
    newest.nativeApiVersion > status.apk.nativeApiVersion
  ) {
    return false;
  }
  await invoke("install_update", {
    signed: await downloadBundleAsBase64(site),
  });
  return true;
}

/** Most APKs differ only in their web code, which updates without them. */
async function tellAboutNewApp(ports: Ports, status: Status): Promise<boolean> {
  const response = await fetch(`${releases}/main-latest`);
  const release = (await response.json()) as { readonly body: string };
  const changedAt = /nativeChangedAt: (\d+)/.exec(release.body)?.[1];
  if (Number(changedAt ?? 0) <= status.apk.nativeChangedAt) {
    return false;
  }
  ports.buildNotices.send({ kind: "needsNewApp", preview: null });
  return true;
}

async function downloadInfo(address: string): Promise<WebAppInfo> {
  const response = await download(address, "build.json");
  return (await response.json()) as WebAppInfo;
}

async function downloadBundleAsBase64(address: string): Promise<string> {
  const response = await download(address, "bundle.signed");
  const bytes = new Uint8Array(await response.arrayBuffer());
  return btoa(Array.from(bytes, (byte) => String.fromCharCode(byte)).join(""));
}

async function download(address: string, file: string): Promise<Response> {
  const response = await fetch(`${address}/${file}`, {
    cache: "no-store",
  });
  if (!response.ok) {
    throw new Error(`${file}: ${String(response.status)}`);
  }
  return response;
}

async function showInstalled(): Promise<void> {
  await invoke("show_installed");
}

/** A preview may not have the screen that another build shows. */
function startAtToday(): void {
  location.replace("/");
}

function startAtSameScreen(): void {
  location.reload();
}

let isBeingReplaced = false;

/**
 * Only once: the page keeps running until the next one is there, and a second
 * `show_installed` would undo an update that is about to start.
 */
async function replacePage(
  chooseNext: () => Promise<void>,
  startNext: () => void,
): Promise<void> {
  if (isBeingReplaced) {
    return;
  }
  isBeingReplaced = true;
  try {
    await chooseNext();
    startNext();
  } catch (error) {
    isBeingReplaced = false;
    throw error;
  }
}
