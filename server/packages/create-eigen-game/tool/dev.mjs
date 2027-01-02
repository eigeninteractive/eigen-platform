import { execFileSync, spawn } from "node:child_process";
import { randomBytes } from "node:crypto";
import { appendFileSync, existsSync, readFileSync, rmSync, watch } from "node:fs";
import { createInterface } from "node:readline/promises";
import { setTimeout as delay } from "node:timers/promises";
import { parseEnv } from "node:util";
import { startInbox } from "./inbox.mjs";

const mode = process.argv[2] ?? "web";
const manager = process.env.npm_config_user_agent?.startsWith("pnpm/") ? "pnpm" : "npm";
const run = (command, args, cwd = ".") => execFileSync(command, args, { cwd, stdio: ["ignore", "inherit", "inherit"] });
const vars = "server/.dev.vars";

if (mode === "reset") {
  const prompt = createInterface({ input: process.stdin, output: process.stdout });
  const answer = await prompt.question("Erase local Worker state including games and accounts? Type reset to continue. ");
  prompt.close();
  if (answer === "reset") rmSync("server/.wrangler/state", { recursive: true, force: true });
  process.exit(0);
}
if (!existsSync("server/node_modules/.bin/wrangler")) throw new Error("Install dependencies in server/ first.");
const secret = () => randomBytes(32).toString("hex");
const values = existsSync(vars) ? parseEnv(readFileSync(vars, "utf8")) : {};
const url = values.BETTER_AUTH_URL || "http://localhost:8787";
const { origin, hostname, protocol, port } = new URL(url);
if (url !== origin || hostname !== "localhost" || protocol !== "http:" || !Number(port)) {
  throw new Error("Set local BETTER_AUTH_URL to http://localhost:<port>.");
}
if (mode === "doctor") {
  if (process.argv.includes("--links")) {
    const { checkLinks } = await import("./links.mjs");
    await checkLinks(origin);
  } else {
    run("flutter", ["doctor"]);
    run(manager, ["run", "contract:check"]);
    if (existsSync("branding.json")) run("node", [process.argv[1], "assets", "check"]);
  }
  process.exit(0);
}

for (const [key, value] of Object.entries({ BETTER_AUTH_SECRET: secret(), SOCKET_TICKET_SECRET: secret(), LOCAL_INBOX_KEY: secret(), EMAIL_SENDER: "local", GOOGLE_CLIENT_ID: "", BETTER_AUTH_URL: url, WEB_APP_ORIGIN: "http://localhost:7357" })) {
  if (!(key in values) || (!values[key] && value && key !== "EMAIL_SENDER")) {
    appendFileSync(vars, `\n${key}=${value}\n`, { mode: 0o600 });
    values[key] = value;
  }
}
if (values.EMAIL_SENDER === "local") {
  await startInbox(values.LOCAL_INBOX_KEY);
}
run(manager, ["run", "db:migrate:local"], "server");
if (existsSync("server/seed.sql")) run("node_modules/.bin/wrangler", ["d1", "execute", "GAME_DB", "--local", "--file=./seed.sql"], "server");
if (mode !== "server") run(manager, ["run", "contract"]);
const children = new Set();
function start(command, args, cwd, io) {
  const child = spawn(command, args, { cwd, stdio: io });
  children.add(child);
  child.once("exit", (code) => {
    children.delete(child);
    process.exit(code ?? 1);
  });
}
process.once("exit", () => {
  for (const child of children) child.kill();
});
for (const signal of ["SIGINT", "SIGTERM"]) process.once(signal, () => process.exit(0));
start("node_modules/.bin/wrangler", ["dev", "--local", "--port", port, "--show-interactive-dev-session=false"], "server", ["ignore", "inherit", "inherit"]);
// Wait for the route the app uses. A configuration error needs a fix, not a retry.
const deadline = Date.now() + 60000;
while (true) {
  const response = await fetch(new URL("/api/auth/session", url), { signal: AbortSignal.timeout(10000) }).catch(() => null);
  if (response?.ok) break;
  if (response) throw new Error("Session check failed. Check server/.dev.vars and the Worker log.");
  if (Date.now() >= deadline) throw new Error("Worker did not start.");
  await delay(500);
}

if (mode !== "server") {
  const android = mode === "android";
  const device = android ? JSON.parse(execFileSync("flutter", ["devices", "--machine"], { encoding: "utf8" })).find((d) => d.emulator && d.targetPlatform.startsWith("android")) : null;
  if (android && !device) throw new Error("Start an Android emulator and retry.");
  start(
    "flutter",
    [
      "run",
      "-d",
      android ? device.id : "chrome",
      ...(android ? [] : ["--web-hostname", "localhost", "--web-port", "7357"]),
      "--dart-define-from-file=app-config.json",
      `--dart-define=API_BASE_URL=${android ? `http://10.0.2.2:${port}` : url}`,
      `--dart-define=GOOGLE_CLIENT_ID=${values.GOOGLE_CLIENT_ID}`,
      `--dart-define=EMAIL_OTP_ENABLED=${Boolean(values.EMAIL_SENDER)}`,
    ],
    "app",
    "inherit",
  );
  let timer;
  watch("server/src/module", { recursive: true }, () => {
    clearTimeout(timer);
    timer = setTimeout(() => {
      try {
        run(manager, ["run", "contract"]);
        console.log("Contract updated. Press r in Flutter to reload.");
      } catch {
        console.error("Fix the contract error and save again.");
      }
    }, 500);
  });
}
