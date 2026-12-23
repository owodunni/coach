import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";

const release = "https://native-1.coach-owodunni.pages.dev";
const newestApk = "https://apk.coach-owodunni.pages.dev";
const preview = "https://pr-12.coach-owodunni.pages.dev";

interface Shell {
  readonly apkPullRequest?: number;
  readonly debugApk?: boolean;
  readonly link?: string;
  readonly preview?: number;
  readonly rejection?: string;
}

/** Stands in for the Rust side, which has its own tests. */
async function openInApp(page: Page, shell: Shell = {}): Promise<void> {
  await page.addInitScript((shell) => {
    let shown = shell.preview ?? null;
    const answers: Record<string, () => unknown> = {
      build_status: () => ({
        apkChangedAt: 100,
        apkPullRequest: shell.apkPullRequest ?? null,
        followsMain: shell.debugApk !== true,
        nativeLevel: 1,
        newestKnown: 100,
        preview: sessionStorage.getItem("started") === "yes" ? 12 : shown,
      }),
      start_preview: () => {
        if (shell.rejection !== undefined) {
          return Promise.reject(shell.rejection as unknown as Error);
        }
        sessionStorage.setItem("started", "yes");
        return null;
      },
      leave_preview: () => {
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
    Object.assign(window, {
      isTauri: true,
      calls,
      __TAURI_INTERNALS__: {
        transformCallback: () => 1,
        invoke: (command: string, args?: { signed?: string }) => {
          calls.push(
            args?.signed === undefined ? command : `${command} ${args.signed}`,
          );
          sessionStorage.setItem("calls", JSON.stringify(calls));
          return Promise.resolve().then(() => answers[command]?.());
        },
      },
    });
  }, shell);
  await page.goto("/");
}

async function serve(page: Page, url: string, body: unknown): Promise<void> {
  await page.route(url, (route) =>
    route.fulfill({
      json: body,
      headers: { "Access-Control-Allow-Origin": "*" },
    }),
  );
}

function calls(page: Page): Promise<string[]> {
  return page.evaluate(() => (window as unknown as { calls: string[] }).calls);
}

test.beforeEach(async ({ page }) => {
  await page.route("https://*.pages.dev/**", (route) => route.abort());
  await page.route("https://github.com/**", (route) => route.abort());
});

test("installs a newer release for the next start", async ({ page }) => {
  await serve(page, `${release}/build.json`, { builtAt: 200 });
  await serve(page, `${release}/bundle.json`, "newest");
  await openInApp(page);
  await expect
    .poll(() => calls(page))
    .toEqual(
      expect.arrayContaining(["confirm_build", 'install_update "newest"']),
    );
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
  expect(asked.filter((url) => url.includes("pages.dev"))).toEqual([]);
});

test("offers a pull request's APK the newer builds of that pull request", async ({
  page,
}) => {
  await serve(page, `${preview}/build.json`, {
    builtAt: 200,
    nativeChangedAt: 100,
  });
  await serve(page, `${preview}/bundle.json`, "newest");
  await openInApp(page, { debugApk: true, apkPullRequest: 12 });
  await expect(
    page.getByText("There is a newer build of pull request 12."),
  ).toBeVisible();
  expect(await calls(page)).not.toContain('update_now "newest"');

  await page.getByRole("button", { name: "Update now" }).click();
  // Not `poll`, which gives up when the app reloads while it asks.
  await expect(async () => {
    const updates = (await calls(page)).filter((call) =>
      /^(update|confirm)/.test(call),
    );
    expect(updates).toEqual([
      "confirm_build",
      'update_now "newest"',
      "confirm_build",
    ]);
  }).toPass({ timeout: 5000 });
});

test("offers a pull request's APK a new one when the native code changed", async ({
  page,
}) => {
  await serve(page, `${preview}/build.json`, {
    builtAt: 200,
    nativeChangedAt: 200,
  });
  await openInApp(page, { debugApk: true, apkPullRequest: 12 });
  await expect(page.getByRole("link", { name: "Download it" })).toHaveAttribute(
    "href",
    /previews\/coach-pr-12\.apk$/,
  );
});

test("does not offer an APK that differs only in its web code", async ({
  page,
}) => {
  await serve(page, `${newestApk}/build.json`, {
    builtAt: 200,
    nativeChangedAt: 100,
  });
  const answered = page.waitForResponse(`${newestApk}/build.json`);
  await openInApp(page);
  await answered;
  await expect(page.getByText("There is a new version of Coach")).toBeHidden();
});

test("offers a new APK when the native code changed", async ({ page }) => {
  await serve(page, `${newestApk}/build.json`, {
    builtAt: 200,
    nativeChangedAt: 200,
  });
  await openInApp(page);
  await expect(page.getByText("There is a new version of Coach")).toBeVisible();
  await expect(page.getByRole("link", { name: "Download it" })).toHaveAttribute(
    "href",
    /main-latest\/coach\.apk$/,
  );
  await page.getByRole("button", { name: "Not now" }).click();
  await expect(page.getByText("There is a new version of Coach")).toBeHidden();
});

test("opens a preview from its link, and leaves it", async ({ page }) => {
  await serve(page, `${preview}/bundle.json`, "preview");
  await openInApp(page, { link: "coach://preview/12" });
  await expect(page.getByText("Preview of pull request 12")).toBeVisible();
  await page.getByRole("button", { name: "Leave the preview" }).click();
  await expect(page.getByText("Preview of pull request 12")).toBeHidden();
});

test("offers the pull request's APK when its preview needs one", async ({
  page,
}) => {
  await serve(page, `${preview}/bundle.json`, "preview");
  await openInApp(page, {
    link: "coach://preview/12",
    rejection: "needsNewApp",
  });
  await expect(page.getByRole("link", { name: "Download it" })).toHaveAttribute(
    "href",
    /previews\/coach-pr-12\.apk$/,
  );
});

test("says so when a preview cannot be opened", async ({ page }) => {
  await openInApp(page, { link: "coach://preview/12" });
  await expect(page.getByText("Could not open the preview")).toBeVisible();
});

test("ignores a link to anything but a pull request", async ({ page }) => {
  await openInApp(page, { link: "coach://preview/evil.example" });
  await expect.poll(() => calls(page)).toContain("confirm_build");
  await expect(page.getByText("preview")).toBeHidden();
});

for (const colorScheme of ["light", "dark"] as const) {
  test(`the notice is accessible in ${colorScheme} mode`, async ({ page }) => {
    await page.emulateMedia({ colorScheme });
    await openInApp(page, { preview: 12 });
    await expect(page.getByText("Preview of pull request 12")).toBeVisible();
    const accessibility = await new AxeBuilder({ page }).analyze();
    expect(accessibility.violations).toEqual([]);
  });
}
