import { invoke, isTauri } from "@tauri-apps/api/core";
import { getCurrent, onOpenUrl } from "@tauri-apps/plugin-deep-link";
import pages from "../../wrangler.json" with { type: "json" };
import type { Ports } from "../Main.elm";

/** `Status` in `src-tauri/src/builds.rs`. */
interface Status {
  readonly apkChangedAt: number;
  /** The one this APK was built from, or null for main and local builds. */
  readonly apkPullRequest: number | null;
  readonly followsMain: boolean;
  readonly nativeLevel: number;
  readonly newestKnown: number;
  readonly preview: number | null;
}

/** `BuildInfo` in `src-tauri/src/builds/bundle.rs`. */
interface BuildInfo {
  readonly builtAt: number;
  readonly nativeChangedAt: number;
}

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

  const { apkPullRequest } = status;
  if (apkPullRequest !== null) {
    ports.acceptUpdate.subscribe(() => {
      void openBuild(ports, apkPullRequest, "update_now");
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
  } else if (apkPullRequest !== null) {
    await offerUpdate(ports, status, apkPullRequest);
  } else if (status.followsMain) {
    await Promise.allSettled([
      installNewestRelease(status),
      tellAboutNewApp(ports, status),
    ]);
  }
}

async function openLink(ports: Ports, link: string | undefined): Promise<void> {
  // Any web page can open such a link, so it can only name a pull request.
  const number = /^coach:\/\/preview\/([1-9]\d{0,8})$/.exec(link ?? "")?.[1];
  if (link === undefined || number === undefined) {
    return;
  }
  sessionStorage.setItem(handledLinkKey, link);
  await openBuild(ports, Number(number), "start_preview");
}

async function openBuild(
  ports: Ports,
  preview: number,
  command: "start_preview" | "update_now",
): Promise<void> {
  ports.buildNotices.send({ kind: "openingPreview", preview });
  try {
    const signed = await download(pullRequestChannel(preview), "bundle.json");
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
  preview: number,
): Promise<void> {
  const newest = await downloadInfo(pullRequestChannel(preview));
  if (newest.builtAt > status.newestKnown) {
    const kind =
      newest.nativeChangedAt > status.apkChangedAt
        ? "needsNewApp"
        : "updateReady";
    ports.buildNotices.send({ kind, preview });
  }
}

function pullRequestChannel(number: number): string {
  return `pr-${String(number)}.`;
}

/** Each native level has its own address, which keeps the last build it can run. */
async function installNewestRelease(status: Status): Promise<void> {
  const channel = `native-${String(status.nativeLevel)}.`;
  const newest = await downloadInfo(channel);
  if (newest.builtAt > status.newestKnown) {
    const signed = await download(channel, "bundle.json");
    await invoke("install_update", { signed: await signed.text() });
  }
}

/** Most APKs differ only in their web code, which updates without them. */
async function tellAboutNewApp(ports: Ports, status: Status): Promise<void> {
  const newestApk = await downloadInfo("apk.");
  if (newestApk.nativeChangedAt > status.apkChangedAt) {
    ports.buildNotices.send({ kind: "needsNewApp", preview: null });
  }
}

async function downloadInfo(channel: string): Promise<BuildInfo> {
  const response = await download(channel, "build.json");
  return (await response.json()) as BuildInfo;
}

async function download(channel: string, file: string): Promise<Response> {
  const response = await fetch(
    `https://${channel}${pages.name}.pages.dev/${file}`,
    { cache: "no-store" },
  );
  if (!response.ok) {
    throw new Error(`${file}: ${String(response.status)}`);
  }
  return response;
}

function showChosenBuild(): void {
  location.replace("/");
}
