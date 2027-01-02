import { symmetricDecrypt, symmetricEncrypt } from "better-auth/crypto";
import { and, eq, sql } from "drizzle-orm";
import type { Context } from "hono";
import { generateCookie, getCookie } from "hono/cookie";
import { authRateLimit } from "../d1/auth-schema.js";
import { orm } from "../d1/orm.js";
import { identities, users } from "../d1/schema.js";
import { AuthError, bindPlayer, claimsFor, playerId } from "./identity.js";
import { createAuth, lifetime } from "./provider.js";

const error = (message: string, status = 400) => Response.json({ error: message }, { status });
const authHeaders = (token: string) => new Headers({ authorization: `Bearer ${token}` });

export function sessions(c: Context, d1: D1Database, appName: string, origins: readonly string[]) {
  const request = c.req.raw;
  const { auth, origin, secret, local, google, emailEnabled, handle: authenticate } = createAuth(c.env, d1, appName, origins);
  const url = new URL(request.url);
  // Android's emulator reaches the same loopback Worker via 10.0.2.2.
  const allowed = local ? url.protocol === "http:" && url.port === new URL(origin).port && ["localhost", "127.0.0.1", "10.0.2.2"].includes(url.hostname) : url.origin === origin;
  if (!allowed) throw new AuthError("Invalid authentication origin");
  const db = orm(d1);
  const expected = request.headers.get("x-eigen-player");
  // Never exchange ambient browser credentials for a readable bearer.
  const browser = ["cookie", "origin", "sec-fetch-mode", "sec-fetch-site"].some((key) => request.headers.has(key));
  const native = request.headers.get("x-eigen-client") === "native";
  if (browser && (native || request.headers.has("authorization"))) throw new AuthError("Mixed session credentials");
  const name = local ? "eigen_session" : "__Host-eigen_session";
  const pending = `${name}_pending`;
  const cookie = (key: string, value: string, maxAge: number) => generateCookie(key, value, { secure: !local, httpOnly: true, sameSite: "Lax", path: "/", maxAge });
  const token = request.headers.get("authorization")?.match(/^Bearer (.+)$/i)?.[1] ?? getCookie(c, name);
  const read = async (value?: string) => (value ? await auth.api.getSession({ headers: authHeaders(value) }) : null);
  // Pending proofs are short-lived, bound to this guest, and unusable as
  // bearer tokens until the player explicitly confirms the account switch.
  const openPending = async (value: string | undefined, guestId: string | undefined) => {
    if (!value || !guestId) return undefined;
    try {
      const data = JSON.parse(await symmetricDecrypt({ key: secret, data: value }));
      if (data.guestId === guestId && data.expires > Date.now() && typeof data.token === "string") return data.token as string;
    } catch {
      /* Invalid proof. */
    }
    return undefined;
  };
  async function verify() {
    const session = await read(token);
    if (!session) throw new AuthError("Invalid or expired session");
    // Provision only at login. A request racing deletion can never recreate a player.
    const row = await db
      .select({ user: users })
      .from(identities)
      .innerJoin(users, eq(users.id, identities.playerId))
      .where(and(eq(identities.userId, session.user.id), eq(identities.deleting, false)))
      .get();
    if (!row || (expected && row.user.id !== expected)) throw new AuthError("Invalid or expired session");
    return { claims: claimsFor(session.user, row.user.id), user: row.user };
  }
  async function handle() {
    if (request.headers.has("authorization") && !native) throw new AuthError("Native client required");
    const path = c.req.path.slice("/api/auth/".length);
    const callback = path === "callback/google" && !!google && request.method === "GET";
    if (path === "session" && request.method === "GET") {
      const session = await read(token);
      const id = session && (await playerId(d1, session.user.id));
      const switching = !!session?.user.isAnonymous && !!(await read(await openPending(getCookie(c, pending), session.user.id)));
      const headers = new Headers();
      if (id && token && !native) headers.append("set-cookie", cookie(name, token, lifetime));
      return Response.json({ user: id && session ? { id, isAnonymous: !!session.user.isAnonymous } : null, switching }, { headers });
    }
    if (!callback && (request.method !== "POST" || !request.headers.get("content-type")?.startsWith("application/json"))) return error("Unsupported authentication request", 404);
    const data = callback ? {} : await request.json<Record<string, unknown>>().catch(() => null);
    if (!data || typeof data !== "object") return error("Expected JSON");
    const headers = new Headers();
    function set(key: string, value: string, age: number) {
      if (!native) headers.append("set-cookie", cookie(key, value, age));
    }
    const current = await read(token);
    // The HttpOnly cookie is shared by tabs. A stale view must never mutate
    // another account or silently turn a lost guest upgrade into fresh sign-in.
    if (expected && !(path === "sign-out" && !current)) {
      const actual = current ? await playerId(d1, current.user.id) : "signed-out";
      if (expected !== actual) return error("Session changed", 409);
    }
    const candidate = await openPending(native && typeof data.pending === "string" ? data.pending : getCookie(c, pending), current?.user.id);
    async function revoke(value?: string) {
      if (value) await auth.api.signOut({ headers: authHeaders(value) });
    }
    function success(value: string, id: string, isAnonymous: boolean) {
      set(name, value, lifetime);
      set(pending, "", 0);
      return Response.json({ user: { id, isAnonymous }, ...(native ? { token: value } : {}) }, { headers });
    }
    if (path === "sign-out" || path === "cancel") {
      await revoke(candidate);
      set(pending, "", 0);
      if (path === "sign-out") {
        await revoke(token);
        set(name, "", 0);
      }
      return Response.json({ ok: true }, { headers });
    }
    if (path === "switch") {
      const next = await read(candidate);
      if (!current?.user.isAnonymous || !candidate || !next || next.user.isAnonymous || Date.now() - next.session.createdAt.getTime() > 300000) return error("Account switch expired", 401);
      const id = await playerId(d1, next.user.id);
      if (!id) return error("Account unavailable", 401);
      await revoke(token);
      return success(candidate, id, false);
    }
    if (current && !current.user.isAnonymous) return error("Sign out first", 409);
    // Only forward a fixed subset of Better Auth's endpoints and fields. In
    // particular never pass the guest cookie into automatic account linking.
    let route: string;
    let verificationKey: string | undefined;
    let body: Record<string, unknown> = {};
    if (path === "guest" && !current) route = "sign-in/anonymous";
    else if ((path === "send" || path === "email") && emailEnabled && typeof data.email === "string") {
      const email = data.email.trim().toLowerCase();
      if (email.length > 254 || !/^\S+@\S+\.\S+$/.test(email)) return error("Invalid email");
      if (path === "send") {
        route = "email-otp/send-verification-otp";
        body = { email, type: "sign-in" };
      } else {
        route = "sign-in/email-otp";
        body = { email, otp: data.otp };
      }
      // Separate keys keep resends from resetting the verification limit.
      const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(email));
      const key = `${path}:${Array.from(new Uint8Array(digest)).join(".")}`;
      const now = Date.now();
      const limit = path === "send" ? 1 : 10;
      const cooldown = path === "send" ? 30_000 : 15 * 60_000;
      const { count, lastRequest } = authRateLimit;
      const expired = sql`${lastRequest} <= ${now - cooldown}`;
      // Reserve an attempt atomically before calling Better Auth.
      const result = await db
        .insert(authRateLimit)
        .values({ id: crypto.randomUUID(), key, lastRequest: now, count: 1 })
        .onConflictDoUpdate({
          target: authRateLimit.key,
          set: { lastRequest: now, count: sql`case when ${expired} then 1 else ${count} + 1 end` },
          setWhere: sql`${count} < ${limit} or ${expired}`,
        })
        .returning();
      if (!result.length) return error("Please wait before trying again", 429);
      if (path === "email") verificationKey = key;
    } else if (path === "google" && google) {
      if (native && (typeof data.idToken !== "string" || !data.idToken)) return error("Missing Google credential");
      route = "sign-in/social";
      body = native ? { provider: "google", idToken: { token: data.idToken } } : { provider: "google", callbackURL: origin, disableRedirect: true };
    } else if (callback) route = "callback/google";
    else return error("Unknown authentication method", 404);
    const upstream = new Headers({ "content-type": "application/json" });
    for (const field of ["cf-connecting-ip", "user-agent", "origin", ...(callback ? ["cookie"] : [])]) {
      const value = request.headers.get(field);
      if (value) upstream.set(field, value);
    }
    const response = await authenticate(new Request(`${origin}/api/auth/${route}${callback ? url.search : ""}`, { method: callback ? "GET" : "POST", headers: upstream, body: callback ? undefined : JSON.stringify(body) }), current?.session.id);
    if (!callback && !response.ok) return error("Sign-in failed. Check the code or try again.", Math.max(response.status, 400));
    if (verificationKey) await db.delete(authRateLimit).where(eq(authRateLimit.key, verificationKey));
    if (path === "send") return Response.json({ ok: true });
    if (path === "google" && !native) {
      for (const value of response.headers.getSetCookie()) headers.append("set-cookie", value);
      return Response.json({ url: (await response.json<{ url: string }>()).url }, { headers });
    }
    const issued = response.headers.get("set-auth-token");
    const session = await read(issued ?? undefined);
    if (!issued || !session) {
      if (callback) return new Response("Google sign-in did not finish. Close this window and retry, or use an email code for addresses outside Gmail and Google Workspace.", { status: 401 });
      return error("Sign-in failed.", 401);
    }
    const player = await bindPlayer(d1, session.user, current?.user);
    const proof = player ? null : await symmetricEncrypt({ key: secret, data: JSON.stringify({ token: issued, guestId: current?.user.id, expires: Date.now() + 300000 }) });
    if (proof) set(pending, proof, 300);
    if (callback) {
      if (player) {
        set(name, issued, lifetime);
        set(pending, "", 0);
      }
      headers.set("content-type", "text/html; charset=utf-8");
      return new Response("<!doctype html><title>Sign-in complete</title>You may close this window.<script>window.close()</script>", { headers });
    }
    return player ? success(issued, player.uid, player.isAnonymous) : Response.json({ switching: true, ...(native ? { pending: proof } : {}) }, { headers });
  }
  return { verify, handle };
}
