import { readFileSync } from "node:fs";
import { defineConfig } from "playwright/test";

const root = process.env.SCAFFOLD_ROOT;
if (!root) throw new Error("Run ./tool/check.sh scaffold web");
const { API_BASE_URL: baseURL } = JSON.parse(readFileSync(`${root}/app/app-config.json`, "utf8"));

export default defineConfig({
  testMatch: "browser.smoke.mjs",
  outputDir: `${root}/test-results`,
  use: { baseURL, viewport: { width: 390, height: 844 } },
  webServer: { cwd: root, command: "pnpm run dev:server", url: `${baseURL}/api/auth/session` },
  fullyParallel: true,
  workers: 2,
  timeout: 45000,
  expect: { timeout: 15000 },
});
