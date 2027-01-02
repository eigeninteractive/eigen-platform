// Check public settings locally before asking Wrangler for deployed secret names.
import { execFileSync } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { resolve } from "node:path";

const { parse } = createRequire(resolve("package.json"))("jsonc-parser");

const errors = [];
const worker = parse(readFileSync("server/wrangler.jsonc", "utf8"), errors, { allowTrailingComma: true });
if (errors.length || !worker?.vars) throw new Error("Check vars in server/wrangler.jsonc.");
const app = JSON.parse(readFileSync("app/app-config.json", "utf8"));
const { BETTER_AUTH_URL: base, EMAIL_SENDER: sender, EMAIL_FROM: from, GOOGLE_CLIENT_ID: google, AWS_REGION: region, WEB_APP_ORIGIN: web } = worker.vars;
if (!base?.startsWith("https://") || new URL(base).origin !== base || base !== app.API_BASE_URL || base !== web) throw new Error("Set API_BASE_URL, BETTER_AUTH_URL and WEB_APP_ORIGIN to the same HTTPS origin.");
if (existsSync("branding.json")) execFileSync(process.execPath, [process.argv[1], "assets", "check"], { stdio: "inherit" });
if ((google ?? "") !== app.GOOGLE_CLIENT_ID) throw new Error("Set the same GOOGLE_CLIENT_ID in app-config.json and wrangler.jsonc.");
if (app.EMAIL_OTP_ENABLED !== Boolean(sender)) throw new Error("EMAIL_OTP_ENABLED in app-config.json must match EMAIL_SENDER in wrangler.jsonc.");
if (sender && (!["resend", "ses"].includes(sender) || !from?.trim())) throw new Error("Configure Resend or SES and EMAIL_FROM.");
if (sender === "ses" && !/^[a-z0-9-]+$/.test(region ?? "")) throw new Error("Configure AWS_REGION for SES.");

if (app.FIREBASE_PUSH_ENABLED && (!worker.vars.FIREBASE_PROJECT_ID?.trim() || !app.FIREBASE_VAPID_KEY?.trim() || app.FIREBASE_VAPID_KEY.includes("REPLACE_ME"))) {
  throw new Error("Configure FIREBASE_PROJECT_ID and FIREBASE_VAPID_KEY for web push.");
}

const secrets = JSON.parse(execFileSync("node_modules/.bin/wrangler", ["secret", "list", "--format", "json"], { cwd: "server", encoding: "utf8" }));
const required = ["BETTER_AUTH_SECRET", "SOCKET_TICKET_SECRET"];
if (app.FIREBASE_PUSH_ENABLED) required.push("FIREBASE_CLIENT_EMAIL", "FIREBASE_PRIVATE_KEY");
if (google) required.push("GOOGLE_CLIENT_SECRET");
if (sender === "resend") required.push("RESEND_API_KEY");
if (sender === "ses") required.push("AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY");
const missing = required.filter((name) => !secrets.some((s) => s.name === name));
if (missing.length) throw new Error(`Missing Worker secrets: ${missing.join(", ")}`);
