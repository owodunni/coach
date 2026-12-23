import { invoke, isTauri } from "@tauri-apps/api/core";
import { getCurrent, onOpenUrl } from "@tauri-apps/plugin-deep-link";
import type { Ports } from "../Main.elm";

/** `Status` in `src-tauri/src/builds.rs`. */
interface Status {
  readonly apkChangedAt: number;
  /** The one this APK was built for, or null for main and local builds. */
  readonly apkPreview: string | null;
  readonly followsMain: boolean;
  readonly nativeLevel: number;
  readonly newestKnown: number;
  readonly preview: string | null;
}

/** `BuildInfo` in `src-tauri/src/builds/bundle.rs`. */
interface BuildInfo {
  readonly builtAt: number;
  readonly nativeChangedAt: number;
  readonly nativeLevel: number;
}

/** `cloudflare.config.ts` serves main here, and each preview at a subdomain. */
const site = "coach.jardoole.xyz";

/** `.github/workflows/android.yml` describes the newest APK there. */
const newestApk =
  "https://api.github.com/repos/owodunni/coach/releases/tags/main-latest";

const handledLinkKey = "handledPreviewLink";

export function keepUpToDate(ports: Ports): void {
  // `tauri dev` shows the code on the computer, which no update should replace.
  if (isTauri() && !import.meta.env.DEV) {
    void start(ports);
  }
}

async function start(ports: Ports): Promise<void> {
  ports.closePreview.subscribe(() => {
    void invoke("leave_preview").then(showChosenBuild);
  });
  await onOpenUrl((links) => {
    void openLink(ports, links[0]);
  });
  const status = await invoke<Status>("build_status");

  // Only now, so that a build that does not get this far is undone.
  await invoke("confirm_build");

  const { apkPreview } = status;
  if (apkPreview !== null) {
    ports.acceptUpdate.subscribe(() => {
      void openBuild(ports, apkPreview, "update_now");
    });
  }

  if (status.preview !== null) {
    ports.buildNotices.send({
      kind: "showingPreview",
      preview: status.preview,
    });
  }

  // The app still has the link it was opened with after showing the preview.
  const link = (await getCurrent())?.[0];
  if (link !== undefined && link !== sessionStorage.getItem(handledLinkKey)) {
    await openLink(ports, link);
  } else if (status.preview !== null) {
    return;
  } else if (apkPreview !== null) {
    await offerUpdate(ports, status, apkPreview);
  } else if (status.followsMain) {
    await Promise.allSettled([
      installNewestRelease(status),
      tellAboutNewApp(ports, status),
    ]);
  }
}

async function openLink(ports: Ports, link: string | undefined): Promise<void> {
  // Any web page can open such a link, so it can only name a preview.
  const preview = /^coach:\/\/preview\/([a-z0-9-]{1,40})$/.exec(
    link ?? "",
  )?.[1];
  if (link === undefined || preview === undefined) {
    return;
  }
  sessionStorage.setItem(handledLinkKey, link);
  await openBuild(ports, preview, "start_preview");
}

async function openBuild(
  ports: Ports,
  preview: string,
  command: "start_preview" | "update_now",
): Promise<void> {
  ports.buildNotices.send({ kind: "openingPreview", preview });
  try {
    const signed = await download(`${preview}.${site}`, "bundle.json");
    await invoke(command, { signed: await signed.text() });
    showChosenBuild();
  } catch (error) {
    const kind = error === "needsNewApp" ? "needsNewApp" : "previewFailed";
    ports.buildNotices.send({ kind, preview });
  }
}

/** Asks first, so that what someone is testing never changes under them. */
async function offerUpdate(
  ports: Ports,
  status: Status,
  preview: string,
): Promise<void> {
  const newest = await downloadInfo(`${preview}.${site}`);
  if (newest.builtAt > status.newestKnown) {
    const kind =
      newest.nativeChangedAt > status.apkChangedAt
        ? "needsNewApp"
        : "updateReady";
    ports.buildNotices.send({ kind, preview });
  }
}

/** An APK too old for the newest build keeps the one it has, and is told so. */
async function installNewestRelease(status: Status): Promise<void> {
  const newest = await downloadInfo(site);
  if (
    newest.builtAt > status.newestKnown &&
    newest.nativeLevel <= status.nativeLevel
  ) {
    const signed = await download(site, "bundle.json");
    await invoke("install_update", { signed: await signed.text() });
  }
}

/** Most APKs differ only in their web code, which updates without them. */
async function tellAboutNewApp(ports: Ports, status: Status): Promise<void> {
  const response = await fetch(newestApk);
  const release = (await response.json()) as { readonly body: string };
  const changedAt = /nativeChangedAt: (\d+)/.exec(release.body)?.[1];
  if (Number(changedAt ?? 0) > status.apkChangedAt) {
    ports.buildNotices.send({ kind: "needsNewApp", preview: null });
  }
}

async function downloadInfo(host: string): Promise<BuildInfo> {
  const response = await download(host, "build.json");
  return (await response.json()) as BuildInfo;
}

async function download(host: string, file: string): Promise<Response> {
  const response = await fetch(`https://${host}/${file}`, {
    cache: "no-store",
  });
  if (!response.ok) {
    throw new Error(`${file}: ${String(response.status)}`);
  }
  return response;
}

function showChosenBuild(): void {
  location.replace("/");
}
