import { defineConfig } from "playwright/test";

const root = process.env.SCAFFOLD_ROOT;
if (!root) throw new Error("Run ./tool/check.sh scaffold web");
const baseURL = "http://localhost:8787";

export default defineConfig({
  testMatch: "browser.smoke.mjs",
  outputDir: `${root}/test-results`,
  use: { baseURL, viewport: { width: 390, height: 844 } },
  webServer: { cwd: root, command: "node tool/dev.mjs server", url: `${baseURL}/api/auth/session` },
  fullyParallel: true,
  workers: 2,
  timeout: 45000,
  expect: { timeout: 15000 },
});
