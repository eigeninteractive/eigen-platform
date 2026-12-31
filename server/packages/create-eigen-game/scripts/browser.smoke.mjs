import { expect, test } from "playwright/test";

const button = (page, name) => page.getByRole("button", { name, exact: true });

test("WebKit opens a guest session online and restores it offline", async ({ playwright, baseURL }) => {
  // A persistent profile allows WebKit to grant storage to the Drift worker.
  const context = await playwright.webkit.launchPersistentContext("", { viewport: { width: 390, height: 844 } });
  try {
    const page = context.pages()[0];
    const response = await page.goto(baseURL);
    expect(response.headers()["content-security-policy"]).toContain("frame-ancestors 'none'");
    await button(page, "Play as guest").click();
    await expect(button(page, "New Solo Game")).toBeVisible();
    await page.evaluate(async () => navigator.serviceWorker.ready.then(() => true));
    await context.setOffline(true);
    expect((await page.reload()).fromServiceWorker()).toBe(true);
    await expect(page.getByRole("status", { name: /Offline/ })).toBeVisible();
    await expect(button(page, "New Solo Game")).toBeVisible();
  } finally {
    await context.close();
  }
});

test.describe("Chromium", () => {
  test.use({ serviceWorkers: "block" });
  test("email sign-in survives a storage outage and a second tab", async ({ page, context, request }) => {
    await page.addInitScript(() => {
      Object.defineProperty(window, "localStorage", {
        get() {
          throw new DOMException("Storage disabled", "SecurityError");
        },
      });
    });
    await page.route("**/drift_worker.js", (route) => route.abort());
    await page.goto("/home?label=Game%26score");
    await button(page, "Continue with email").click();
    const email = `smoke-${Date.now()}@example.org`;
    await page.getByRole("textbox", { name: "Email address" }).fill(email);
    await button(page, "Send code").click();
    await expect(button(page, "Verify")).toBeVisible();
    const inbox = await (await request.get("http://127.0.0.1:8788/")).text();
    const code = inbox.split(email)[1].trim().slice(0, 6);
    await page.getByRole("textbox", { name: "6-digit code" }).fill(code);
    await button(page, "Verify").click();
    // Finish sign-in while the worker is still blocked, so recovery must
    // start a fresh sync to populate the solo opponent list.
    await expect(button(page, "New Game")).toBeVisible();
    await expect(page).toHaveURL(/\/home\?label=Game%26score$/);
    await expect(page.getByRole("status", { name: /Browser storage unavailable/ })).toBeVisible();
    await page.unroute("**/drift_worker.js");
    await button(page, "Retry storage").click();
    await expect(button(page, "New Solo Game")).toBeVisible();
    const tab = await context.newPage();
    await tab.goto("/");
    await expect(button(tab, "New Solo Game")).toBeVisible();
  });
});
