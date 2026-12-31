/**
 * `createEngine` is the deployable API. An implementor
 * ships exactly:
 *
 * ```ts
 * import { BaseGameDO, createEngine } from '@eigeninteractive/server';
 * import { gameModule } from './rules';
 *
 * export class GameDO extends BaseGameDO<Env> {
 *   protected readonly gameModule = gameModule;
 *   protected d1(env: Env) { return env.MY_D1; }
 * }
 * export default createEngine({
 *   gameModule,
 *   d1: (env: Env) => env.MY_D1,
 *   gameDO: (env: Env) => env.GAME_DO,
 * });
 * ```
 *
 * hono + @hono/zod-openapi. Two route groups share the `/api` prefix but not
 * their auth: the client-facing engine group (`/api/engine/*`, every route
 * gated by a verified Better Auth session) and the external-bot webhook
 * (`/api/bot/*`, self-authenticated by an HMAC signature). They are
 * separate sub-apps mounted on one `/api` root, so the engine's auth
 * middleware is scoped to the engine sub-app and never touches the bot group.
 * Handlers return only their declared 200 shape; every failure is an
 * HttpError throw rendered by the app-level error handler as `{ error, code? }`.
 */

import type { GameModule } from "@eigeninteractive/rules";
import { createRoute, OpenAPIHono, z } from "@hono/zod-openapi";
import type { ErrorHandler, MiddlewareHandler } from "hono";
import { bodyLimit } from "hono/body-limit";
import { cors } from "hono/cors";
import type { OpenAPIObject } from "openapi3-ts/oas31";
import { type AuthClaims, AuthError, type TokenVerifier } from "./auth/identity.js";
import { ensureUser, type UserRow } from "./auth/provision.js";
import { sessions } from "./auth/sessions.js";
import { registerBotRoutes } from "./bot/routes.js";
import { readEffectiveAccess, requireCapability } from "./commerce/access.js";
import { catalogGates } from "./commerce/capability.js";
import { resolveCommerce } from "./commerce/catalog.js";
import { reconcileCommerce } from "./commerce/reconcile.js";
import { registerCommerceRoutes, registerCommerceWebhookRoutes } from "./commerce/routes.js";
import type { CommerceConfig, ResolvedCommerce } from "./commerce/types.js";
import type { BaseGameDO } from "./do/game-do.js";
import { FirebaseAdminConfigurationError, type FirebaseAdminEffects, firebaseAdminFromEnv } from "./firebase/admin-effects.js";
import { doHistoryStore, type HistoryStore } from "./history/store.js";
import { HttpError } from "./http.js";
import { type LifecycleOptions, runScheduled } from "./lifecycle/cron.js";
import type { EngineOps } from "./lifecycle/purge.js";
import type { GameStub } from "./protocol.js";
import { registerAccountRoutes } from "./routes/account.js";
import { registerAvatarServe, registerAvatarUpload } from "./routes/avatars.js";
import { registerDeviceRoutes } from "./routes/devices.js";
import { registerGameRoutes, registerGameSocketRoute } from "./routes/games.js";
import { registerLinkRoutes } from "./routes/links.js";
import { buildOpsApp } from "./routes/ops.js";
import { registerReadRoutes } from "./routes/reads.js";
import { registerDownloadRoute, registerSiteRoutes } from "./routes/site.js";
import { registerSocialRoutes } from "./routes/social.js";
import { DEFAULT_CREDIT, type ResolvedSite, type SiteConfig } from "./site/config.js";
import { renderLegal } from "./site/legal/index.js";

// ── Public config ─────────────────────────────────────────────────────────────

/** Native deep linking. The Worker generates the two `.well-known` files and
 * store links from this configuration. Browser `/join` and `/game` routes also
 * work without it when Flutter is bound as `ASSETS`. Each platform block is
 * independent: supply only Android, only Apple, or both. */
export interface DeepLinkConfig {
  android?: {
    /** e.g. `com.eigen.rps`. */
    packageName: string;
    /** The signing certs' SHA-256 fingerprints (colon-hex), for App Links. */
    sha256CertFingerprints: string[];
    /** Play Store URL for the "not installed" fallback. */
    storeUrl?: string;
  };
  apple?: {
    /** `TEAMID.BUNDLEID`, the Universal Links `appID`. */
    appId: string;
    /** App Store URL for the "not installed" fallback. */
    storeUrl?: string;
  };
}

/** Opt-in avatar uploads. Absent → the upload/serve routes are not
 * mounted and no R2 binding is needed. Built and tested entirely under local
 * R2 simulation; a real bucket (and thus a card) enters only at deploy. */
export interface AvatarsConfig<TEnv> {
  /** The R2 bucket for avatar objects (key = uid). */
  bucket(env: TEnv): R2Bucket;
  /** Max upload size in bytes; defaults to 2 MiB. */
  maxBytes?: number;
  /** Public base URL for direct-from-bucket reads: a bucket custom domain
   * (`https://avatars.game.com`) or an r2.dev URL. Absent/empty → the worker
   * serves avatars at `/avatars/{uid}` (the zoneless default). Set it and
   * stored `avatarUrl`s point straight at the bucket, so reads never invoke
   * the worker. An `env` accessor so dev (unset) and prod (a var) differ with
   * no code change, the "the flip stays a config change" seam. */
  publicBaseUrl?(env: TEnv): string | undefined;
}

/** The EngineConfig seam: the engine never assumes binding names, so the
 * implementor picks bindings off their own Env. Annotate the accessors' `env`
 * parameter and both type arguments infer. */
export interface EngineConfig<TEnv, TDO extends BaseGameDO<TEnv>> {
  gameModule: GameModule;
  /** The whitelabel app's display name, the single source of truth for the
   * engine's own identity (share metadata and public-page titles today;
   * FCM titles and share copy later). Deliberately top-level, not nested under
   * `deepLink`, so there is one place to set it regardless of which optional
   * feature blocks are enabled. */
  appName: string;
  /** The engine's D1 database (engine-private). */
  d1(env: TEnv): D1Database;
  /** The GameDO namespace binding. */
  gameDO(env: TEnv): DurableObjectNamespace<TDO>;
  /** Browser origins allowed to call the engine from a different origin.
   *
   * Same-origin requests always work. When omitted, the engine trusts the
   * exact origin from the conventional `WEB_APP_ORIGIN` var when it is set.
   * Supply this option to replace that default for multiple or otherwise
   * non-standard browser origins. Paths and wildcards are intentionally
   * unsupported. The list also protects browser WebSocket upgrades, whose
   * `Origin` header is not governed by CORS.
   *
   * Set an empty list to disable the `WEB_APP_ORIGIN` default. */
  clientOrigins?: readonly string[] | ((env: TEnv) => readonly string[]);
  /** Native deep-link verification and store links. Omit for web-only. */
  deepLink?: DeepLinkConfig;
  /** Opt-in avatar uploads. Omit → not mounted. */
  avatars?: AvatarsConfig<TEnv>;
  /** Opt-in commerce, entitlements, fixed capabilities, and commercial limits.
   * Omit to mount no commerce routes and enforce no commercial policy. */
  commerce?: CommerceConfig<TEnv>;
  /** The public web surface: download page, legal documents, crawler files.
   * Omit → not mounted (the worker is API-only). */
  site?: SiteConfig;
  /** Cron-backstop tuning: guest-purge/reap windows and batch caps.
   * Omit for the defaults (`LIFECYCLE_DEFAULTS`); set any subset to
   * override just those. */
  lifecycle?: LifecycleOptions;
  /** Explicit test-only replacements for session verification and Admin
   * effects. Supplying them together prevents a fake verifier from
   * accidentally turning missing production credentials into a nullable
   * runtime path. Leave unset in production. */
  testing?: {
    auth: TokenVerifier;
    firebaseAdmin(env: TEnv): FirebaseAdminEffects;
  };
}

/** {@link AvatarsConfig} with the implementor's Env generic erased: what the
 * routes see. `maxBytes` is resolved to its default here. */
export interface ResolvedAvatars {
  bucket(env: unknown): R2Bucket;
  maxBytes: number;
  publicBaseUrl(env: unknown): string | undefined;
}

export type { LegalConfig, OperatorConfig, ResolvedSite, SiteConfig } from "./site/config.js";
export { DEFAULT_CREDIT } from "./site/config.js";

// ── Internal route context (erases the implementor's Env generics) ────────────

export interface RouteContext {
  gameModule: GameModule;
  /** Latest installed game version. Versions are a contiguous prefix from 1. */
  latestSchemaVersion: number;
  /** The whitelabel app name (see {@link EngineConfig.appName}), read by the
   * `/j` landing page and any future engine-owned copy. */
  appName: string;
  d1(env: unknown): D1Database;
  stub(env: unknown, gameId: string): GameStub;
  testVerifier: TokenVerifier | undefined;
  /** Dedicated secret for short-lived WebSocket tickets. */
  socketTicketSecret(env: unknown): string;
  /** Cross-origin browser clients trusted by this deployment. */
  clientOrigins(env: unknown): readonly string[];
  /** Flutter web assets exposed through Cloudflare's conventional `ASSETS`
   * binding. Null keeps native-only deployments working without web output. */
  webAssets(env: unknown): Fetcher | null;
  /** The engine bot-signing master secret, read from env by the
   * `BOT_SIGNING_SECRET` convention. Null when unset; the `/api/bot/action`
   * route then refuses every request (external bots are unsupported). */
  botSigningSecret(env: unknown): string | null;
  /** The operator secret, read from env by the `OPS_TOKEN` convention. Null when
   * unset, which makes the whole `/api/ops` surface answer 404. */
  opsToken(env: unknown): string | null;
  /** Optional Firebase messaging. */
  firebaseAdmin(env: unknown): FirebaseAdminEffects;
  /** The finished-game replay backend (seam #2). V1 is DO-backed; the
   * cold tier swaps the implementation without touching the route. */
  history(env: unknown): HistoryStore;
  /** Native deep-link verification and store config, or null when the
   * deployment serves web only. Browser `/join` and `/game` routes can still
   * use the Flutter asset binding. */
  deepLink: DeepLinkConfig | null;
  /** Avatar config, or null when uploads are not enabled, in which case the
   * upload/serve routes are then not mounted. */
  avatars: ResolvedAvatars | null;
  /** Resolved and startup-validated commerce policy, or null when disabled. */
  commerce: ResolvedCommerce | null;
  /** Site config, or null when the public web surface is not configured, in which case the
   * landing/legal/crawler routes are then not mounted. */
  site: ResolvedSite | null;
}

/** What the auth middleware resolves for every request. */
export interface Authed {
  claims: AuthClaims;
  user: UserRow;
}

export type AppEnv = { Bindings: object; Variables: { auth: Authed } };

/** A fresh @hono/zod-openapi app with the engine's shared validation-error
 * shape. No basePath: callers mount it under a prefix (`/api/engine`,
 * `/api/bot`) so a validation failure reads the same everywhere. */
function newOpenApiApp() {
  return new OpenAPIHono<AppEnv>({
    // Request-validation failures share the engine error shape.
    defaultHook: (result, c) => {
      if (!result.success) {
        const detail = result.error.issues.map((issue) => (issue.path.length > 0 ? `${issue.path.join(".")}: ${issue.message}` : issue.message)).join("; ");
        return c.json({ error: `Invalid request: ${detail}` }, 400);
      }
    },
  });
}

/** The engine's hono app type, what the route modules register against. Both
 * the authenticated engine group and the HMAC bot group are this shape (a
 * bare @hono/zod-openapi app); the auth difference is per-group middleware, not
 * a different app type. */
export type EngineApp = ReturnType<typeof newOpenApiApp>;

/** Configs and actions are intentionally small JSON documents. Cloudflare's
 * account-level request ceiling starts at 100 MB, which is a transport limit,
 * not an application contract; reject far earlier before auth, parsing, D1, or
 * a Durable Object sees the body. Avatar uploads have their own explicit limit
 * and do not pass through this middleware. */
const GAME_REQUEST_MAX_BYTES = 64 * 1024;
const gameBodyLimit = bodyLimit({
  maxSize: GAME_REQUEST_MAX_BYTES,
  onError: (c) => c.json({ error: "Game request body exceeds 64 KiB" }, 413),
});

const COMMERCE_REQUEST_MAX_BYTES = 256 * 1024;
const commerceBodyLimit = bodyLimit({
  maxSize: COMMERCE_REQUEST_MAX_BYTES,
  onError: (c) => c.json({ error: "Commerce request body exceeds 256 KiB" }, 413),
});

const errorHandler: ErrorHandler<AppEnv> = (error, c) => {
  if (error instanceof HttpError) {
    const headers = error.retryAfterSeconds !== undefined ? { "Retry-After": String(error.retryAfterSeconds) } : undefined;
    return c.json({ error: error.message, ...(error.code !== undefined ? { code: error.code } : {}) }, error.status, headers);
  }
  if (error instanceof AuthError) {
    return c.json({ error: error.message }, 401);
  }
  if (error instanceof FirebaseAdminConfigurationError) {
    return c.json({ error: error.message }, 500);
  }
  // GameBugError, DO integrity throws, storage failures: server faults.
  console.error("unhandled engine error", error);
  return c.json({ error: "Internal server error" }, 500);
};

function authMiddleware(ctx: RouteContext): MiddlewareHandler<AppEnv> {
  return async (c, next) => {
    const token = c.req.header("authorization")?.match(/^Bearer (.+)$/i)?.[1];
    if (ctx.testVerifier && !token) throw new AuthError("Missing bearer token");
    const d1 = ctx.d1(c.env);
    const { claims, user } = ctx.testVerifier ? await ctx.testVerifier.verify(token ?? "").then(async (claims) => ({ claims, user: await ensureUser(d1, claims, Date.now()) })) : await sessions(c, d1, ctx.appName, ctx.clientOrigins(c.env)).verify();
    // Commerce remains reachable in a paid-app deployment; otherwise a user
    // without app.access could never buy, restore, or inspect the entitlement
    // that grants it.
    const commerceSelfService = c.req.path === "/api/engine/commerce" || c.req.path.startsWith("/api/engine/commerce/");
    // Account deletion is a privacy/lifecycle right, never a paid capability.
    const accountDeletion = c.req.method === "DELETE" && c.req.path === "/api/engine/me";
    // Deliberately origin-blind, unlike every other commerce gate: a local game
    // is exempt from being PRICED, but this asks whether the caller may reach
    // the server at all, and importing one is reaching the server.
    if (ctx.commerce !== null && !commerceSelfService && !accountDeletion && catalogGates(ctx.commerce.catalog, "app.access")) {
      const access = await readEffectiveAccess(ctx.d1(c.env), ctx.commerce.catalog, user.id, ctx.commerce.now());
      requireCapability(access, { kind: "app.access" }, "Application access requires an entitlement");
    }
    c.set("auth", { claims, user });
    await next();
  };
}

function isAllowedClientOrigin(ctx: RouteContext, env: unknown, requestUrl: string, origin: string): boolean {
  return origin === new URL(requestUrl).origin || ctx.clientOrigins(env).includes(origin);
}

function browserCors(ctx: RouteContext): MiddlewareHandler<AppEnv> {
  return cors({
    origin: (origin, c) => (isAllowedClientOrigin(ctx, c.env, c.req.url, origin) ? origin : null),
    allowMethods: ["GET", "HEAD", "POST", "PUT", "DELETE", "OPTIONS"],
    credentials: true,
    allowHeaders: ["Authorization", "Content-Type", "X-Eigen-Client", "X-Eigen-Player"],
    maxAge: 86400,
  });
}

/** Assemble the whole worker: the authenticated engine group
 * (`/api/engine/*`), the HMAC-authed external-bot group (`/api/bot/*`), and the
 * unauthed public web surface (`/health`, `/.well-known/*`, `/join/:code`,
 * `/avatars/:uid`), all on one outer app.
 *
 * The engine and bot groups are separate `OpenAPIHono` instances, so the
 * engine's `use("*", auth)` is scoped to it and never runs for `/api/bot/*` or
 * the web routes, which authenticate themselves (HMAC) or are public.
 * Mounting merges each group's OpenAPI operations into the outer document, so a
 * single spec describes both API groups, each with its own security scheme
 * (`session` vs `botHmac`). The web routes are plain (non-OpenAPI) handlers
 * and mounted only when their config block is present. */
export function buildApp(ctx: RouteContext) {
  const engine = newOpenApiApp();
  engine.onError(errorHandler);
  engine.use("/games", gameBodyLimit);
  engine.use("/games/*", gameBodyLimit);
  engine.use("/commerce", commerceBodyLimit);
  engine.use("/commerce/*", commerceBodyLimit);
  engine.use("*", authMiddleware(ctx));
  registerReadRoutes(engine, ctx);
  registerGameRoutes(engine, ctx);
  registerAccountRoutes(engine, ctx);
  registerDeviceRoutes(engine, ctx);
  registerSocialRoutes(engine, ctx);
  if (ctx.commerce !== null) registerCommerceRoutes(engine, ctx);
  if (ctx.avatars !== null) registerAvatarUpload(engine, ctx);

  const bot = newOpenApiApp();
  bot.onError(errorHandler);
  bot.use("/action", gameBodyLimit);
  registerBotRoutes(bot, ctx);

  const commerceWebhook = newOpenApiApp();
  commerceWebhook.onError(errorHandler);
  commerceWebhook.use("*", commerceBodyLimit);
  if (ctx.commerce !== null) registerCommerceWebhookRoutes(commerceWebhook, ctx);

  const app = newOpenApiApp();
  app.onError(errorHandler);
  app.use("*", async (c, next) => {
    await next();
    if (!c.res.headers.get("content-type")?.startsWith("text/html")) return;
    c.header("X-Content-Type-Options", "nosniff");
    c.header("Referrer-Policy", "strict-origin-when-cross-origin");
    c.header("Content-Security-Policy", "frame-ancestors 'none'; base-uri 'self'; object-src 'none'; form-action 'self'");
  });
  // CORS belongs on the outer app, before the authenticated sub-app is
  // mounted. That lets an OPTIONS preflight finish without a session.
  // The public health/avatar reads use the same allowlist because CanvasKit
  // and generated clients may fetch them rather than creating an HTML image.
  app.use("/health", browserCors(ctx));
  app.use("/avatars/*", browserCors(ctx));
  app.use("/api/engine/*", browserCors(ctx));
  app.use("/api/auth/*", browserCors(ctx));
  app.use("/api/*", async (c, next) => {
    const origin = c.req.header("origin");
    if (c.req.path.startsWith("/api/auth/") || c.req.path.startsWith("/api/engine/")) {
      c.header("Cache-Control", "private, no-store");
      if (origin && !isAllowedClientOrigin(ctx, c.env, c.req.url, origin)) throw new HttpError(403, "Untrusted origin");
      if (c.req.header("cookie") && !["GET", "HEAD", "OPTIONS"].includes(c.req.method) && !origin && !c.req.header("authorization")) throw new HttpError(403, "Missing browser origin");
    }
    await next();
  });
  app.use("/api/auth/*", gameBodyLimit);
  app.all("/api/auth/*", async (c) => {
    return sessions(c, ctx.d1(c.env), ctx.appName, ctx.clientOrigins(c.env)).handle();
  });
  app.openAPIRegistry.registerComponent("securitySchemes", "session", { type: "http", scheme: "bearer", description: "Better Auth session for native clients." });
  app.openAPIRegistry.registerComponent("securitySchemes", "browser", { type: "apiKey", in: "cookie", name: "__Host-eigen_session", description: "Secure HttpOnly session cookie." });
  app.openAPIRegistry.registerComponent("securitySchemes", "botHmac", {
    type: "apiKey",
    in: "header",
    name: "Eigen-Signature",
    description: "An external bot's HMAC signature over the exact request body, bound to the `action` domain. Scheme `v1,<base64>`; the per-bot key is `HMAC(BOT_SIGNING_SECRET, botId)`. The engine signs wakes with the same header in the other direction.",
  });
  // Liveness. Unconditional, unauthed, and deliberately does NO I/O: no D1,
  // no DO, no config disclosure. That is what makes it safe to leave open: it
  // costs exactly one worker invocation, the same as the 404 every unknown
  // path already returns, so it adds no amplification surface and needs no
  // rate limiting. A check that touched D1 would be both a cost multiplier and
  // a config leak, and belongs behind a secret instead.
  //
  // In the OpenAPI document (unlike the rest of the public surface) so the
  // generated client can reach it: it is the one call that distinguishes "the
  // device is offline" from "the server is unreachable", which is a real
  // thing for an app to show. `security: []` opts it out of the document-wide
  // bearer requirement.
  //
  // `no-store` matters, because a cached 200 at the edge would keep reporting healthy
  // after the worker stopped being able to serve.
  app.openapi(
    createRoute({
      method: "get",
      path: "/health",
      operationId: "getHealth",
      tags: ["Health"],
      security: [],
      summary: "Liveness probe",
      description:
        "Public, unauthenticated liveness check. Performs no I/O and reads no configuration, so a 200 means only that the worker is deployed and routable. It does **not** imply that D1, the game Durable Objects, or auth are correctly configured. Served `no-store`. Safe to call without a token; a bad token is ignored rather than rejected.",
      responses: {
        200: {
          // `status` is a plain string, NOT a literal/enum. A single-member
          // enum would generate a closed Dart enum, and closed enums are a
          // breaking change to extend, so a later "degraded" would need a
          // schema-version bump and a coordinated client release. The status
          // of a liveness probe is exactly the kind of field that grows, and
          // clients should treat the 200 itself as the signal anyway.
          content: { "application/json": { schema: z.object({ status: z.string() }).openapi("Health") } },
          description: "The worker is deployed and serving",
        },
      },
    }),
    (c) => c.json({ status: "ok" }, 200, { "Cache-Control": "no-store" }),
  );

  // Public web surface: outside /api and unauthed. Link routes are always
  // registered because a web deployment is discovered per request from the
  // conventional ASSETS binding; without ASSETS or native deep-link config
  // they return the normal 404.
  registerLinkRoutes(app, ctx);
  registerDownloadRoute(app, ctx);
  if (ctx.avatars !== null) registerAvatarServe(app, ctx);
  if (ctx.site !== null) registerSiteRoutes(app, ctx);
  // Browser WebSocket APIs cannot attach a bearer header. Keep the upgrade
  // outside session middleware and authenticate it with the short-lived,
  // game-bound ticket issued by the authenticated engine API.
  registerGameSocketRoute(app, ctx);
  app.route("/api/engine", engine);
  app.route("/api/bot", bot);
  app.route("/api/commerce", commerceWebhook);
  // The operator surface, gated by its own secret rather than by a player session: an
  // operator is not a player and holds no user row. Mounted unconditionally
  // because the secret is per-request env, not build-time config; it answers 404
  // for every request when `OPS_TOKEN` is unset.
  app.route("/api/ops", buildOpsApp(ctx));
  return app;
}

// ── The factory ───────────────────────────────────────────────────────────────

/** Apply {@link SiteConfig} defaults and render the legal documents once, at
 * startup. Rendering here rather than per-request keeps prose off the request
 * path entirely. */
function resolveSite(cfg: SiteConfig, appName: string): ResolvedSite {
  const name = cfg.name ?? appName;
  const ogImage = cfg.ogImage ?? "/og-image.png";
  return {
    name,
    tagline: cfg.tagline,
    description: cfg.description ?? cfg.tagline,
    primaryColor: cfg.primaryColor,
    screenshots: cfg.screenshots ?? [],
    ogImage: ogImage.startsWith("/") ? ogImage : `/${ogImage}`,
    // `?? DEFAULT_CREDIT` would be wrong: an explicit `null` means "no credit",
    // and is exactly the value nullish coalescing would swallow.
    madeByCredit: cfg.madeByCredit === undefined ? DEFAULT_CREDIT : cfg.madeByCredit,
    operator: cfg.operator,
    legal: renderLegal(cfg.legal, { appName: name, operator: cfg.operator }),
  };
}

/**
 * Creates the complete Cloudflare Worker for one game deployment.
 *
 * Call this once from the default export of `src/index.ts`. The returned
 * handler mounts the authenticated game API, WebSocket upgrades, scheduled
 * lifecycle work, and any configured public/deep-link routes. Game
 * implementors provide only {@link EngineConfig.gameModule} and binding
 * accessors; routes, persistence, migrations, authentication, and session
 * dispatch stay engine-owned.
 *
 * @example
 * ```ts
 * export default createEngine({
 *   gameModule,
 *   appName: "My Game",
 *   d1: (env: Env) => env.GAME_DB,
 *   gameDO: (env: Env) => env.GAME_DO,
 * });
 * ```
 */
export function createEngine<TEnv extends object, TDO extends BaseGameDO<TEnv>>(cfg: EngineConfig<TEnv, TDO>): ExportedHandler<TEnv> {
  const ctx: RouteContext = {
    gameModule: cfg.gameModule,
    latestSchemaVersion: latestSchemaVersion(cfg.gameModule),
    appName: cfg.appName,
    d1: (env) => cfg.d1(env as TEnv),
    stub: (env, gameId) => {
      const namespace = cfg.gameDO(env as TEnv);
      return namespace.get(namespace.idFromName(gameId));
    },
    testVerifier: cfg.testing?.auth,
    socketTicketSecret: (env) => {
      const secret = (env as Record<string, unknown>).SOCKET_TICKET_SECRET;
      if (typeof secret !== "string" || secret.length < 32) {
        throw new HttpError(500, "SOCKET_TICKET_SECRET must be configured with at least 32 characters");
      }
      return secret;
    },
    clientOrigins: (env) => {
      const configured = cfg.clientOrigins;
      if (configured !== undefined) {
        return typeof configured === "function" ? configured(env as TEnv) : configured;
      }
      const webAppOrigin = (env as Record<string, unknown>).WEB_APP_ORIGIN;
      return typeof webAppOrigin === "string" && webAppOrigin.length > 0 ? [new URL(webAppOrigin).origin] : [];
    },
    webAssets: (env) => {
      const assets = (env as Record<string, unknown>).ASSETS;
      return assets !== null && typeof assets === "object" && "fetch" in assets ? (assets as Fetcher) : null;
    },
    botSigningSecret: (env) => {
      const secret = (env as Record<string, unknown>).BOT_SIGNING_SECRET;
      return typeof secret === "string" && secret.length > 0 ? secret : null;
    },
    opsToken: (env) => {
      const secret = (env as Record<string, unknown>).OPS_TOKEN;
      return typeof secret === "string" && secret.length > 0 ? secret : null;
    },
    firebaseAdmin: (env) => cfg.testing?.firebaseAdmin(env as TEnv) ?? firebaseAdminFromEnv(env),
    history: (env) => doHistoryStore((gameId) => ctx.stub(env, gameId)),
    deepLink: cfg.deepLink ?? null,
    avatars:
      cfg.avatars === undefined
        ? null
        : {
            bucket: (env) => (cfg.avatars as AvatarsConfig<TEnv>).bucket(env as TEnv),
            maxBytes: cfg.avatars.maxBytes ?? 2 * 1024 * 1024,
            publicBaseUrl: (env) => (cfg.avatars as AvatarsConfig<TEnv>).publicBaseUrl?.(env as TEnv),
          },
    commerce: cfg.commerce === undefined ? null : resolveCommerce(cfg.commerce),
    site: cfg.site === undefined ? null : resolveSite(cfg.site, cfg.appName),
  };
  const app = buildApp(ctx);
  const ops = (env: TEnv): EngineOps => ({
    d1: ctx.d1(env),
    stub: (gameId) => ctx.stub(env, gameId),

    avatarBucket: ctx.avatars === null ? null : ctx.avatars.bucket(env),
  });
  return {
    fetch: (request, env, executionCtx) => app.fetch(request, env, executionCtx),
    // The cron backstop: stale-guest purge + abandoned-game reap. No
    // timeout sweep, since the DO deadline alarm owns every turn deadline. Runs
    // in-band; the platform keeps the invocation alive while the promise
    // pends, so no waitUntil is needed.
    scheduled: async (_controller, env) => {
      await runScheduled(ops(env), cfg.lifecycle);
      if (ctx.commerce !== null) {
        await reconcileCommerce(ctx.d1(env), ctx.commerce, env).catch((error) => console.error("cron: commerce reconciliation failed", error));
      }
    },
  };
}

// ── OpenAPI emission (generated here, vendored into the Dart repo) ──────

/** Build the API document from an inert app: route handlers never run, so
 * the context can refuse everything. `appName` is an unused placeholder here:
 * with `deepLink: null` the landing route (its only reader) is never mounted.
 *
 * `version` is an argument rather than a constant in here because it has
 * exactly one correct value, `@eigeninteractive/server`'s own, and changesets
 * owns that value. Baked in as a literal it silently disagrees with the package
 * on the first release: nothing reads it back, and the CI drift check only
 * compares this file against itself, so the lie survives every check. The Dart
 * client's pubspec is stamped from the same source for the same reason. */
/** Validate the installed registry and return its newest version.
 *
 * A deployment retains every published version while games may reference it,
 * so support is exactly the integer prefix `1...latest`. Gaps usually mean an
 * old rules unit was removed and would orphan a retained game; fail at startup
 * instead of discovering that through a player request. An empty registry is
 * allowed for a site- or notification-only Worker and reports latest version 0.
 */
export function latestSchemaVersion(gameModule: GameModule): number {
  const versions = Object.keys(gameModule.versions)
    .map(Number)
    .sort((a, b) => a - b);
  for (let index = 0; index < versions.length; index += 1) {
    const expected = index + 1;
    if (versions[index] !== expected) {
      throw new Error(`createEngine: gameModule.versions must be contiguous from 1; expected ${expected}, found ${versions[index]}`);
    }
  }
  return versions.length;
}

export function openApiDocument(version: string): OpenAPIObject {
  const inert = (): never => {
    throw new Error("openApiDocument(): routes are not executable");
  };
  const app = buildApp({
    gameModule: { versions: {} },
    // Document generation renders schemas, never routes; a real version would be
    // a lie here, since no rules are registered.
    latestSchemaVersion: 0,
    appName: "<unused>",
    d1: inert,
    stub: inert,
    testVerifier: undefined,
    socketTicketSecret: inert,
    clientOrigins: () => [],
    webAssets: () => null,
    botSigningSecret: () => null,
    opsToken: () => null,
    firebaseAdmin: inert,
    history: inert,
    deepLink: null,
    avatars: null,
    commerce: resolveCommerce({ catalog: { free: {}, entitlements: [], offers: [] }, providers: [] }),
    site: null,
  });
  return app.getOpenAPI31Document({
    openapi: "3.1.0",
    info: {
      title: "EigenInteractive Engine API",
      version,
      description: "The server-authoritative game engine API. Client routes (`/api/engine/*`) require a Better Auth session; the external-bot webhook (`/api/bot/action`) is HMAC-authenticated.",
    },
    // Every operation carries a tag; declaring them at the top level gives
    // each one a description, and fixes their order in generated reference
    // documentation (otherwise they appear in first-route-seen order).
    tags: [
      { name: "Games", description: "Create, join, start, play and finish games. The heart of the API: every move is a proposal the server validates against authoritative state." },
      { name: "Me", description: "The signed-in player: profile, username, ratings, rating history and registered devices." },
      { name: "Players", description: "Other players: their public profile, their finished games and their ratings." },
      { name: "Social", description: "Friends, friend requests, blocking and user search." },
      { name: "Bots", description: "The bots this deployment offers as opponents." },
      { name: "Commerce", description: "Optional offers, verified purchases, entitlements, access capabilities, and commercial limits." },
      { name: "BotWebhook", description: "The HMAC-authenticated callback an external bot answers on. Not for clients." },
      { name: "Health", description: "Liveness probe." },
    ],
    // The default requirement is the client's session; the bot webhook
    // overrides it per-operation with `botHmac`.
    security: [{ session: [] }, { browser: [] }],
  });
}
