import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";

const release = "https://coach.jardoole.xyz";
const newestApk =
  "https://api.github.com/repos/owodunni/coach/releases/tags/main-latest";
const previewApks =
  "https://api.github.com/repos/owodunni/coach/releases/tags/previews";
const preview = "https://fix-timer.coach.jardoole.xyz";

/** Not valid as text, like a real one. */
const bundle = Buffer.from([0, 128, 255]);
const installed = `install_update ${bundle.toString("base64")}`;

interface Shell {
  readonly apkPreview?: string;
  readonly debugApk?: boolean;
  /** A command that fails. */
  readonly failing?: string;
  /** A command that answers only after `answerHeld`. */
  readonly held?: string;
  readonly link?: string;
  readonly opened?: readonly string[];
  readonly preview?: string;
  readonly rejection?: string;
}

/**
 * Tests what `src/Builds/updates.ts` decides: what to download, install and offer.
 * This stands in for the Rust side, which has its own tests.
 */
async function openInApp(page: Page, shell: Shell = {}): Promise<void> {
  await page.addInitScript((shell) => {
    let shown = shell.preview ?? null;
    if (shell.opened !== undefined) {
      localStorage.setItem("openedPreviews", JSON.stringify(shell.opened));
    }
    const answers: Record<string, () => unknown> = {
      build_status: () => ({
        apk: {
          commit: "abcdef1234567",
          builtAt: 100,
          nativeCommit: "fedcba7654321",
          nativeChangedAt: 100,
          nativeApiVersion: 1,
          preview: shell.apkPreview ?? null,
        },
        followsMain: shell.debugApk !== true,
        newestBuildSeen: 100,
        preview:
          sessionStorage.getItem("started") === "yes" ? "fix-timer" : shown,
      }),
      start_preview: () => {
        if (shell.rejection !== undefined) {
          return Promise.reject(shell.rejection as unknown as Error);
        }
        sessionStorage.setItem("started", "yes");
        return null;
      },
      show_installed: () => {
        shown = null;
        sessionStorage.removeItem("started");
      },
      "plugin:deep-link|get_current": () =>
        shell.link === undefined ? null : [shell.link],
    };
    // Kept over a reload, which is how the app shows another build.
    const calls = JSON.parse(
      sessionStorage.getItem("calls") ?? "[]",
    ) as string[];
    let answerHeld = (): void => undefined;
    const held = new Promise<void>((resolve) => {
      answerHeld = resolve;
    });
    Object.assign(window, {
      isTauri: true,
      calls,
      answerHeld,
      __TAURI_INTERNALS__: {
        transformCallback: () => 1,
        invoke: (command: string, args?: { signed?: string }) => {
          calls.push(
            args?.signed === undefined ? command : `${command} ${args.signed}`,
          );
          sessionStorage.setItem("calls", JSON.stringify(calls));
          if (command === shell.failing) {
            return Promise.reject(new Error(command));
          }
          return (command === shell.held ? held : Promise.resolve()).then(() =>
            answers[command]?.(),
          );
        },
      },
    });
  }, shell);
  await page.goto("/");
}

/** A preview's own build.json, which the tests' build of main does not have. */
async function runPreview(page: Page): Promise<void> {
  await page.route("**/build.json", (route) =>
    route.fulfill({
      json: {
        commit: "1234567abcdef",
        builtAt: 200,
        nativeCommit: "fedcba7654321",
        preview: "fix-timer",
        branch: "fix/timer",
      },
    }),
  );
}

async function openSettings(page: Page): Promise<void> {
  await page.getByRole("link", { name: "Settings" }).click();
  await expect(page.getByRole("heading", { name: "Web app" })).toBeVisible();
}

async function serve(page: Page, url: string, body: unknown): Promise<void> {
  await page.route(url, (route) =>
    route.fulfill({
      body: Buffer.isBuffer(body) ? body : JSON.stringify(body),
      headers: { "Access-Control-Allow-Origin": "*" },
    }),
  );
}

function calls(page: Page): Promise<string[]> {
  return page.evaluate(() => (window as unknown as { calls: string[] }).calls);
}

test.beforeEach(async ({ page }) => {
  await page.route("https://*.jardoole.xyz/**", (route) => route.abort());
  await page.route("https://api.github.com/**", (route) => route.abort());
  await page.route("https://github.com/**", (route) => route.abort());
});

test("installs a newer release for the next start", async ({ page }) => {
  await serve(page, `${release}/build.json`, {
    builtAt: 200,
    nativeApiVersion: 1,
  });
  await serve(page, `${release}/bundle.signed`, bundle);
  await openInApp(page);
  await expect
    .poll(() => calls(page))
    .toEqual(expect.arrayContaining(["confirm_started", installed]));
});

test("keeps the build it has when the newest needs a newer APK", async ({
  page,
}) => {
  await serve(page, `${release}/build.json`, {
    builtAt: 200,
    nativeApiVersion: 2,
  });
  await serve(page, `${release}/bundle.signed`, bundle);
  await serve(page, newestApk, { body: "nativeChangedAt: 200" });
  await openInApp(page);
  await expect(page.getByText("There is a new version of Coach")).toBeVisible();
  expect(await calls(page)).not.toContain(installed);
});

test("does not update a local debug build", async ({ page }) => {
  const asked: string[] = [];
  page.on("request", (request) => asked.push(request.url()));
  await openInApp(page, { debugApk: true });
  await expect
    .poll(() => calls(page))
    .toContain("plugin:deep-link|get_current");
  // Any request the app made on its own comes before this one.
  await page.evaluate(() => fetch("/build.json"));
  expect(asked.filter((url) => url.includes("https://"))).toEqual([]);
});

test("offers the APK of a preview its newer builds", async ({ page }) => {
  await serve(page, `${preview}/build.json`, {
    builtAt: 200,
    nativeChangedAt: 100,
  });
  await serve(page, `${preview}/bundle.signed`, bundle);
  await openInApp(page, { debugApk: true, apkPreview: "fix-timer" });
  await expect(
    page.getByText("There is a newer build of “fix-timer”."),
  ).toBeVisible();
  expect(await calls(page)).not.toContain(installed);

  await page.getByRole("button", { name: "Update now" }).click();
  // Not `poll`, which gives up when the app reloads while it asks.
  await expect(async () => {
    const updates = (await calls(page)).filter((call) =>
      /^(install|show|confirm)/.test(call),
    );
    expect(updates).toEqual([
      "confirm_started",
      installed,
      "show_installed",
      "confirm_started",
    ]);
  }).toPass({ timeout: 5000 });
});

test("offers the APK of a preview a new one when the native code changed", async ({
  page,
}) => {
  await serve(page, `${preview}/build.json`, {
    builtAt: 200,
    nativeChangedAt: 200,
  });
  await openInApp(page, { debugApk: true, apkPreview: "fix-timer" });
  await expect(page.getByRole("link", { name: "Download it" })).toHaveAttribute(
    "href",
    /previews\/coach-fix-timer\.apk$/,
  );
});

test("does not offer an APK that differs only in its web code", async ({
  page,
}) => {
  await serve(page, newestApk, { body: "Signed. nativeChangedAt: 100" });
  const answered = page.waitForResponse(newestApk);
  await openInApp(page);
  await answered;
  await expect(page.getByText("There is a new version of Coach")).toBeHidden();
});

test("offers a new APK when the native code changed", async ({ page }) => {
  await serve(page, newestApk, { body: "Signed. nativeChangedAt: 200" });
  await openInApp(page);
  await expect(page.getByText("There is a new version of Coach")).toBeVisible();
  await expect(page.getByRole("link", { name: "Download it" })).toHaveAttribute(
    "href",
    /main-latest\/coach\.apk$/,
  );

  await page.getByRole("link", { name: "Start workout" }).click();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeInViewport({ ratio: 1 });
  await expect(page.getByText("There is a new version of Coach")).toBeVisible();
  await page.getByRole("button", { name: "Not now" }).click();
  await expect(page.getByText("There is a new version of Coach")).toBeHidden();
});

test("opens a preview from its link, and leaves it", async ({ page }) => {
  await serve(page, `${preview}/bundle.signed`, bundle);
  await runPreview(page);
  await openInApp(page, { link: "coach://preview/fix-timer" });
  // The preview starts after a reload, which would undo opening the settings.
  await expect(async () => {
    const starts = (await calls(page)).filter(
      (call) => call === "confirm_started",
    );
    expect(starts).toHaveLength(2);
  }).toPass({ timeout: 5000 });
  await openSettings(page);
  await expect(page.getByText("You are trying “fix-timer”.")).toBeVisible();
  await expect(
    page.getByRole("link", { name: "Pull request" }),
  ).toHaveAttribute(
    "href",
    "https://github.com/owodunni/coach/pull/fix%2Ftimer",
  );

  await page.unroute("**/build.json");
  await page.getByRole("button", { name: "Leave the preview" }).click();
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeVisible();
  await openSettings(page);
  await expect(page.getByText("You are trying")).toBeHidden();
  await expect(
    page.getByRole("button", { name: "fix-timer", exact: true }),
  ).toBeVisible();
});

test("leaves a preview only after it has confirmed its start", async ({
  page,
}) => {
  await runPreview(page);
  await openInApp(page, { preview: "fix-timer", held: "confirm_started" });
  await openSettings(page);
  await page.getByRole("button", { name: "Leave the preview" }).click();
  // Any command the tap gave on its own comes before this one.
  await page.evaluate(() => fetch("/build.json"));
  expect(await calls(page)).toContain("confirm_started");
  expect(await calls(page)).not.toContain("show_installed");

  await page.evaluate(() => {
    (window as unknown as { answerHeld: () => void }).answerHeld();
  });
  await expect(async () => {
    expect(await calls(page)).toContain("show_installed");
  }).toPass({ timeout: 5000 });
});

test("opens a preview only after its own start is confirmed", async ({
  page,
}) => {
  await serve(page, `${preview}/bundle.signed`, bundle);
  await openInApp(page, { opened: ["fix-timer"], held: "confirm_started" });
  await openSettings(page);
  const downloaded = page.waitForResponse(`${preview}/bundle.signed`);
  await page.getByRole("button", { name: "fix-timer", exact: true }).click();
  await (await downloaded).finished();
  await page.evaluate(() => fetch("/build.json"));
  const start = `start_preview ${bundle.toString("base64")}`;
  expect(await calls(page)).toContain("confirm_started");
  expect(await calls(page)).not.toContain(start);

  await page.evaluate(() => {
    (window as unknown as { answerHeld: () => void }).answerHeld();
  });
  await expect(async () => {
    expect(await calls(page)).toContain(start);
  }).toPass({ timeout: 5000 });
});

test("can leave a preview that failed to confirm its start", async ({
  page,
}) => {
  await runPreview(page);
  await openInApp(page, { preview: "fix-timer", failing: "confirm_started" });
  await openSettings(page);
  await page.getByRole("button", { name: "Leave the preview" }).click();
  await expect(async () => {
    expect(await calls(page)).toContain("show_installed");
  }).toPass({ timeout: 5000 });
});

test("says so when a preview cannot be opened because the start failed", async ({
  page,
}) => {
  await serve(page, `${preview}/bundle.signed`, bundle);
  await openInApp(page, { opened: ["fix-timer"], failing: "confirm_started" });
  await openSettings(page);
  await page.getByRole("button", { name: "fix-timer", exact: true }).click();
  await expect(page.getByText("Could not open the preview")).toBeVisible();
  expect(await calls(page)).not.toContain(
    `start_preview ${bundle.toString("base64")}`,
  );
});

test("leaves a preview once when tapped twice", async ({ page }) => {
  await runPreview(page);
  await openInApp(page, { preview: "fix-timer", held: "show_installed" });
  await openSettings(page);
  await page.getByRole("button", { name: "Leave the preview" }).dblclick();
  await page.evaluate(() => fetch("/build.json"));
  const left = (await calls(page)).filter((call) => call === "show_installed");
  expect(left).toHaveLength(1);
});

test("the settings switch to a preview opened before", async ({ page }) => {
  await serve(page, `${preview}/bundle.signed`, bundle);
  await openInApp(page, { opened: ["other", "fix-timer"] });
  await openSettings(page);
  await page.getByRole("button", { name: "fix-timer", exact: true }).click();
  await expect(async () => {
    expect(await calls(page)).toContain(
      `start_preview ${bundle.toString("base64")}`,
    );
  }).toPass({ timeout: 5000 });
});

test("the settings forget a preview", async ({ page }) => {
  await openInApp(page, { opened: ["other", "fix-timer"] });
  await openSettings(page);
  await page.getByRole("button", { name: "Forget fix-timer" }).click();
  await expect(
    page.getByRole("button", { name: "fix-timer", exact: true }),
  ).toBeHidden();
  await expect(
    page.getByRole("button", { name: "other", exact: true }),
  ).toBeVisible();
});

test("a preview in its own APK cannot be left", async ({ page }) => {
  await runPreview(page);
  await openInApp(page, { debugApk: true, apkPreview: "fix-timer" });
  await openSettings(page);
  await expect(page.getByRole("link", { name: "Pull request" })).toBeVisible();
  await expect(
    page.getByRole("button", { name: "Leave the preview" }),
  ).toBeHidden();
});

test("offers the APK of a preview that needs one", async ({ page }) => {
  await serve(page, `${preview}/bundle.signed`, bundle);
  await serve(page, previewApks, { assets: [{ name: "coach-fix-timer.apk" }] });
  await openInApp(page, {
    link: "coach://preview/fix-timer",
    rejection: "needsNewApp",
  });
  await expect(page.getByRole("link", { name: "Download it" })).toHaveAttribute(
    "href",
    /previews\/coach-fix-timer\.apk$/,
  );
});

test("offers the newest release when a preview has no APK of its own", async ({
  page,
}) => {
  await serve(page, `${preview}/bundle.signed`, bundle);
  await serve(page, previewApks, { assets: [{ name: "coach-other.apk" }] });
  await openInApp(page, {
    link: "coach://preview/fix-timer",
    debugApk: true,
    rejection: "needsNewApp",
  });
  await expect(page.getByRole("link", { name: "Download it" })).toHaveAttribute(
    "href",
    /main-latest\/coach\.apk$/,
  );
});

test("says so when a preview cannot be opened", async ({ page }) => {
  await openInApp(page, { link: "coach://preview/fix-timer" });
  await expect(page.getByText("Could not open the preview")).toBeVisible();
});

test("ignores a link to anything but a preview", async ({ page }) => {
  await openInApp(page, { link: "coach://preview/evil.example" });
  await expect.poll(() => calls(page)).toContain("confirm_started");
  await expect(page.getByText("preview")).toBeHidden();
});

test("the settings show the commits of the APK", async ({ page }) => {
  await openInApp(page);
  await page.getByRole("link", { name: "Settings" }).click();
  await expect(
    page.getByRole("heading", { name: "Android app" }),
  ).toBeVisible();
  await expect(page.getByRole("link", { name: "abcdef1" })).toBeVisible();
  await expect(page.getByRole("link", { name: "fedcba7" })).toBeVisible();
});

for (const colorScheme of ["light", "dark"] as const) {
  test(`the notice is accessible in ${colorScheme} mode`, async ({ page }) => {
    await page.emulateMedia({ colorScheme });
    await openInApp(page, { link: "coach://preview/fix-timer" });
    await expect(page.getByText("Could not open the preview")).toBeVisible();
    const accessibility = await new AxeBuilder({ page }).analyze();
    expect(accessibility.violations).toEqual([]);
  });

  test(`the previews are accessible in ${colorScheme} mode`, async ({
    page,
  }) => {
    await page.emulateMedia({ colorScheme });
    await runPreview(page);
    await openInApp(page, { preview: "fix-timer", opened: ["other"] });
    await openSettings(page);
    await expect(
      page.getByRole("button", { name: "Leave the preview" }),
    ).toBeVisible();
    const accessibility = await new AxeBuilder({ page }).analyze();
    expect(accessibility.violations).toEqual([]);
  });
}
