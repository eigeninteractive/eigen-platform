import { env } from "cloudflare:workers";
import { exportJWK, generateKeyPair, SignJWT } from "jose";
import { afterEach, describe, expect, it, vi } from "vitest";
import { mailer } from "../src/auth/mail.js";
import { createWorker } from "../src/engine.js";
import { testGame } from "./worker.js";

const settings = {
  GOOGLE_CLIENT_ID: "",
  GOOGLE_CLIENT_SECRET: "",
  ...env,
  DB: env.DB,
  GAME_DO: env.GAME_DO,
  BETTER_AUTH_URL: "http://localhost:8787",
  BETTER_AUTH_SECRET: "a-long-test-secret-only-for-the-local-workerd-suite",
  EMAIL_SENDER: "local",
  LOCAL_INBOX_KEY: "local-test",
  WEB_APP_ORIGIN: "http://localhost:7357",
};
const engine = createWorker({ gameModule: testGame, appName: "Test", d1: (e: typeof settings) => e.DB, gameDO: (e: typeof settings) => e.GAME_DO });
const fetchGame = engine.fetch;
if (!fetchGame) throw new Error("missing handler");
const call = (path: string, body?: object, headers: Record<string, string> = {}, method = body ? "POST" : "GET") =>
  fetchGame(new Request(`${settings.BETTER_AUTH_URL}/api/${path}`, { method, headers: { "content-type": "application/json", "cf-connecting-ip": "192.0.2.1", ...headers }, body: body ? JSON.stringify(body) : undefined }), settings, {} as ExecutionContext) as Promise<Response>;
const native = { "x-eigen-client": "native" };
const bearer = (token: string) => ({ ...native, authorization: `Bearer ${token}` });
const login = async (headers = native) => {
  const response = await call("auth/guest", {}, headers);
  expect(response.status).toBe(200);
  return (await response.json<{ token: string }>()).token;
};
afterEach(async () => {
  vi.restoreAllMocks();
  // Independent flows run on the same local D1 binding and test IP.
  await env.DB.prepare("DELETE FROM auth_rate_limit").run();
});
describe("Better Auth with D1", () => {
  it("limits local session requests to the configured loopback port and emulator alias", async () => {
    const config = { ...settings, BETTER_AUTH_URL: "http://localhost:51871" };
    const session = (origin: string) => fetchGame(new Request(`${origin}/api/auth/session`), config, {} as ExecutionContext) as Promise<Response>;
    expect((await session("http://10.0.2.2:51871")).status).toBe(200);
    expect((await session("http://localhost:8787")).status).toBe(401);
    expect((await session("http://game.example:51871")).status).toBe(401);
  });

  it("requires an explicit choice, supports browser cookies and revokes sessions", async () => {
    const web = { origin: settings.WEB_APP_ORIGIN };
    expect(await (await call("auth/session", undefined, web)).json()).toEqual({ user: null, switching: false });
    const response = await call("auth/guest", {}, web);
    expect(response.status).toBe(200);
    const body = await response.json<{ user: { id: string; isAnonymous: boolean } }>();
    expect(body).toEqual({ user: { id: expect.any(String), isAnonymous: true } });
    expect(response.headers.get("cache-control")).toContain("no-store");
    expect(response.headers.get("set-cookie")).toContain("HttpOnly");
    const cookie = response.headers.get("set-cookie")?.split(";")[0] ?? "";
    expect((await call("engine/me", undefined, { ...web, cookie })).status).toBe(200);
    expect((await call("auth/guest", {}, { ...native, cookie })).status).toBe(403);
    const browserHeaders: Record<string, string>[] = [{ origin: web.origin }, { "sec-fetch-mode": "cors" }, { "sec-fetch-site": "same-origin" }];
    for (const headers of browserHeaders) {
      expect((await call("auth/guest", {}, { ...native, ...headers })).status).toBe(401);
    }
    expect((await call("engine/me", undefined, { ...web, authorization: "Bearer invalid", cookie })).status).toBe(401);
    const stale = { ...web, cookie, "x-eigen-player": "wrong-player" };
    expect((await call("engine/me", undefined, stale)).status).toBe(401);
    expect((await call("auth/sign-out", {}, stale)).status).toBe(409);
    expect((await call("engine/me", undefined, { ...web, cookie, "x-eigen-player": body.user.id })).status).toBe(200);
    expect((await call("auth/sign-out", {}, { origin: "https://untrusted.test", cookie })).status).toBe(403);
    expect((await call("auth/sign-out", {}, { ...web, cookie })).status).toBe(200);
    expect((await call("engine/me", undefined, { ...web, cookie })).status).toBe(401);
  });
  it("keeps the verification budget across resends and releases it after cooldown", async () => {
    let otp = "";
    vi.spyOn(globalThis, "fetch").mockImplementation(async (_, init) => {
      otp = JSON.parse(String(init?.body)).otp;
      return new Response("OK");
    });
    const email = `${crypto.randomUUID()}@example.org`;
    await call("auth/send", { email }, native);
    const wrong = { email, otp: otp === "000000" ? "111111" : "000000" };
    expect((await call("auth/email", wrong, native)).status).toBe(400);
    // The tenth attempt can follow immediately. A fresh code cannot grant an eleventh.
    await env.DB.prepare("UPDATE auth_rate_limit SET count=9 WHERE key LIKE 'email:%'").run();
    expect((await call("auth/email", wrong, native)).status).toBe(400);
    await env.DB.prepare("UPDATE auth_rate_limit SET last_request=0 WHERE key LIKE 'send:%'").run();
    expect((await call("auth/send", { email }, native)).status).toBe(200);
    expect((await call("auth/email", { email: email.toUpperCase(), otp }, native)).status).toBe(429);
    await env.DB.prepare("UPDATE auth_rate_limit SET last_request=0 WHERE key LIKE 'email:%'").run();
    expect((await call("auth/email", { email, otp }, native)).status).toBe(200);
    expect(await env.DB.prepare("SELECT count FROM auth_rate_limit WHERE key LIKE 'email:%'").first()).toBeNull();
  });
  it("upgrades in place, retires guest credentials, prevents replay and keeps a conflicting guest until confirmation", async () => {
    let otp = "";
    vi.spyOn(globalThis, "fetch").mockImplementation(async (_, init) => {
      otp = JSON.parse(String(init?.body)).otp;
      return new Response("OK");
    });
    const first = bearer(await login());
    const profile = async (h: Record<string, string>) => (await call("auth/session", undefined, h)).json<{ user: { id: string; isAnonymous: boolean } }>();
    const initial = (await profile(first)).user;
    const email = `${crypto.randomUUID()}@example.org`;
    expect((await call("auth/send", { email }, first)).status).toBe(200);
    expect(otp).toMatch(/^\d{6}$/);
    expect((await call("auth/send", { email }, first)).status).toBe(429);
    const linked = await call("auth/email", { email, otp }, first);
    expect(linked.status).toBe(200);
    const account = bearer((await linked.json<{ token: string }>()).token);
    expect((await profile(account)).user).toEqual({ id: initial.id, isAnonymous: false });
    expect((await call("engine/me", undefined, first)).status).toBe(401);
    await env.DB.prepare("DELETE FROM auth_rate_limit").run();
    expect((await call("auth/email", { email, otp }, native)).status).toBe(400);
    const second = bearer(await login());
    const original = await profile(second);
    for (const action of ["cancel", "switch"]) {
      await env.DB.prepare("DELETE FROM auth_rate_limit").run();
      expect((await call("auth/send", { email }, second)).status).toBe(200);
      const pending = await (await call("auth/email", { email, otp }, second)).json<{ pending: string; switching: boolean }>();
      expect(pending.switching).toBe(true);
      expect((await call("engine/me", undefined, bearer(pending.pending))).status).toBe(401);
      expect(await profile(second)).toEqual(original);
      const result = await call(`auth/${action}`, { pending: pending.pending }, second);
      expect(result.status).toBe(200);
      if (action === "cancel") expect(await profile(second)).toEqual(original);
      else expect((await profile(bearer((await result.json<{ token: string }>()).token))).user.id).toBe(initial.id);
    }
    expect((await call("engine/me", undefined, account, "DELETE")).status).toBe(204);
    expect((await call("engine/me", undefined, account)).status).toBe(401);
  });
});

it.each([false, true])("binds browser OAuth to its initiating session (changed=%s)", async (changed) => {
  const config = { ...settings, GOOGLE_CLIENT_ID: "test.apps.googleusercontent.com", GOOGLE_CLIENT_SECRET: "test-google-secret" };
  const login = await fetchGame(new Request(`${settings.BETTER_AUTH_URL}/api/auth/google`, { method: "POST", headers: { "content-type": "application/json", origin: settings.WEB_APP_ORIGIN }, body: "{}" }), config, {} as ExecutionContext);
  expect(login.status).toBe(200);
  const url = new URL((await login.json<{ url: string }>()).url);
  expect(url.hostname).toBe("accounts.google.com");
  const state = url.searchParams.get("state");
  expect(state).toBeTruthy();
  let cookie = login.headers
    .getSetCookie()
    .map((c) => c.split(";")[0])
    .join("; ");
  expect(cookie).not.toBe("");
  if (changed) {
    const other = await call("auth/guest", {}, { origin: settings.WEB_APP_ORIGIN });
    expect(other.status).toBe(200);
    cookie += `; ${other.headers.getSetCookie()[0]?.split(";")[0]}`;
  }
  const payload = { sub: "google-user-1", name: "Test Player", email: "test-player@gmail.com", email_verified: true };
  const encode = (data: object) => btoa(JSON.stringify(data)).replaceAll("=", "").replaceAll("+", "-").replaceAll("/", "_");
  vi.spyOn(globalThis, "fetch").mockImplementation(async (input) => {
    expect(String(input instanceof Request ? input.url : input)).toBe("https://oauth2.googleapis.com/token");
    return Response.json({ access_token: "test-access", token_type: "Bearer", expires_in: 3600, id_token: [encode({ alg: "RS256" }), encode(payload), "test"].join(".") });
  });
  const callback = await fetchGame(new Request(`${settings.BETTER_AUTH_URL}/api/auth/callback/google?${new URLSearchParams({ state: state ?? "", code: "test-code" })}`, { headers: { cookie } }), config, {} as ExecutionContext);
  if (changed) {
    expect(callback.status).toBe(401);
    expect(callback.headers.get("set-cookie")).toBeNull();
    expect(await (await call("auth/session", undefined, { cookie })).json()).toMatchObject({ user: { isAnonymous: true } });
    return;
  }
  expect(callback.status).toBe(200);
  expect(await env.DB.prepare("SELECT access_token, refresh_token, id_token FROM auth_account WHERE provider_id='google'").first()).toEqual({ access_token: null, refresh_token: null, id_token: null });
  expect(callback.headers.get("set-cookie")).toContain("eigen_session=");
  expect(callback.headers.get("location")).toBeNull();
  const webCookie = callback.headers
    .getSetCookie()
    .map((c) => c.split(";")[0])
    .join("; ");
  const googlePlayer = await (await call("auth/session", undefined, { cookie: webCookie })).json<{ user: { id: string } }>();
  let code = "";
  vi.restoreAllMocks();
  vi.spyOn(globalThis, "fetch").mockImplementation(async (_, init) => {
    code = JSON.parse(String(init?.body)).otp;
    return new Response("OK");
  });
  const email = payload.email;
  expect((await call("auth/send", { email }, native)).status).toBe(200);
  const emailSession = await (await call("auth/email", { email, otp: code }, native)).json<{ token: string }>();
  expect(await (await call("auth/session", undefined, bearer(emailSession.token))).json()).toMatchObject({ user: { id: googlePlayer.user.id } });
});

it("gives first-time email players a usable display name", async () => {
  const email = "first-player@example.org";
  let otp = "";
  vi.spyOn(globalThis, "fetch").mockImplementation(async (_, init) => {
    otp = JSON.parse(String(init?.body)).otp;
    return new Response("OK");
  });
  expect((await call("auth/send", { email }, native)).status).toBe(200);
  const result = await (await call("auth/email", { email, otp }, native)).json<{ token: string; user: { id: string; isAnonymous: boolean } }>();
  expect(result.user.isAnonymous).toBe(false);
  const me = await (await call("engine/me", undefined, bearer(result.token))).json<{ displayName: string; username: string }>();
  expect(me.displayName).toBeTruthy();
  expect(me.displayName).toBe(me.username);
});

it("keeps development capture local and delivers through the selected sender", async () => {
  expect(() => mailer({ EMAIL_SENDER: "local", LOCAL_INBOX_KEY: "test" }, false, "Test")).toThrow();
  const messages: Request[] = [];
  vi.spyOn(globalThis, "fetch").mockImplementation(async (input, init) => {
    messages.push(new Request(input, init));
    return Response.json({});
  });
  const options = { EMAIL_FROM: "games@example.org", AWS_REGION: "us-east-1", AWS_ACCESS_KEY_ID: "test", AWS_SECRET_ACCESS_KEY: "test", RESEND_API_KEY: "test" };
  for (const sender of ["resend", "ses"]) await mailer({ ...options, EMAIL_SENDER: sender }, false, "Example")?.("player@example.org", "123456");
  expect(messages.map((m) => new URL(m.url).hostname)).toEqual(["api.resend.com", "email.us-east-1.amazonaws.com"]);
  for (const message of messages) {
    expect(message.headers.has("authorization")).toBe(true);
    expect(await message.text()).toContain("123456");
  }
});

it("accepts a native Google ID token only for this game's OAuth client", async () => {
  const config = { ...settings, GOOGLE_CLIENT_ID: "test.apps.googleusercontent.com", GOOGLE_CLIENT_SECRET: "test-google-secret" };
  const { privateKey, publicKey } = await generateKeyPair("RS256");
  const jwk = { ...(await exportJWK(publicKey)), alg: "RS256", kid: "test" };
  vi.spyOn(globalThis, "fetch").mockImplementation(async (input) => {
    expect(String(input instanceof Request ? input.url : input)).toBe("https://www.googleapis.com/oauth2/v3/certs");
    return Response.json({ keys: [jwk] });
  });
  const signIn = async (audience: string) => {
    const idToken = await new SignJWT({ name: "Native Player", email: "test-native@gmail.com", email_verified: true }).setProtectedHeader({ alg: "RS256", kid: jwk.kid }).setSubject("test-native").setIssuer("https://accounts.google.com").setAudience(audience).setIssuedAt().setExpirationTime("5m").sign(privateKey);
    return fetchGame(new Request(new URL("/api/auth/google", settings.BETTER_AUTH_URL), { method: "POST", headers: { ...native, "content-type": "application/json" }, body: JSON.stringify({ idToken }) }), config, {} as ExecutionContext) as Promise<Response>;
  };
  expect((await signIn("other.apps.googleusercontent.com")).status).toBe(401);
  const signedIn = await signIn(config.GOOGLE_CLIENT_ID);
  expect(signedIn.status).toBe(200);
  const { token } = await signedIn.json<{ token: string }>();
  expect(await (await call("auth/session", undefined, bearer(token))).json()).toMatchObject({ user: { isAnonymous: false } });
});

it("supports guest-only deployments with secure cookies and rejects unconfigured methods", async () => {
  const origin = "https://game.example";
  const config = { ...settings, BETTER_AUTH_URL: origin, WEB_APP_ORIGIN: origin, EMAIL_SENDER: "" };
  const post = (path: string) => fetchGame(new Request(new URL(`/api/auth/${path}`, origin), { method: "POST", headers: { origin, "content-type": "application/json" }, body: JSON.stringify({ email: "guest@example.org" }) }), config, {} as ExecutionContext) as Promise<Response>;
  for (const path of ["send", "email", "google"]) expect((await post(path)).status).toBe(404);
  const response = await post("guest");
  expect(response.status).toBe(200);
  const cookie = response.headers.getSetCookie()[0];
  expect(cookie).toMatch(/^__Host-eigen_session=/);
  expect(cookie).toContain("Secure");
  expect(cookie).toContain("HttpOnly");
  expect(cookie).not.toContain("Domain");
});
