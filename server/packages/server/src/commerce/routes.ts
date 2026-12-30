import { createRoute, z } from "@hono/zod-openapi";
import { requireRegistered } from "../auth/registration.js";
import type { EngineApp, RouteContext } from "../engine.js";
import { HttpError } from "../http.js";
import { errorShape } from "../routes/wire.js";
import { readEffectiveAccess } from "./access.js";
import { acquireCheckout, finishCheckout, releaseCheckout, reserveCheckout } from "./checkout.js";
import { readProviderAccount, recordProviderAccount, recordVerifiedEvent, recordVerifiedTransaction } from "./ledger.js";
import { ProviderRefusal } from "./provider-kit.js";
import { acknowledgeIfNeeded } from "./provider-lifecycle.js";
import type { CommerceOffer, CommerceProvider, ResolvedCommerce } from "./types.js";
import { accessSnapshotShape, checkoutBodyShape, claimBodyShape, commerceCatalogShape, managementBodyShape, restoreBodyShape, urlShape } from "./wire.js";

const commerceErrors = {
  400: { content: { "application/json": { schema: errorShape } }, description: "Invalid commerce request" },
  401: { content: { "application/json": { schema: errorShape } }, description: "Missing or invalid token" },
  403: { content: { "application/json": { schema: errorShape } }, description: "A recoverable account or entitlement is required" },
  404: { content: { "application/json": { schema: errorShape } }, description: "Unknown offer or provider" },
  409: { content: { "application/json": { schema: errorShape } }, description: "Purchase is pending or conflicts with another account" },
  502: { content: { "application/json": { schema: errorShape } }, description: "The commerce provider could not verify the operation" },
} as const;

function commerce(ctx: RouteContext) {
  if (ctx.commerce === null) throw new HttpError(404, "Commerce is not enabled");
  return ctx.commerce;
}

function provider(ctx: RouteContext, key: string): CommerceProvider<unknown> {
  const found = commerce(ctx).providers.get(key);
  if (found === undefined) throw new HttpError(404, `Unknown commerce provider: ${key}`);
  return found;
}

/**
 * The adapters a catalog request should actually consult.
 *
 * Omitting `provider` asks for every registered storefront, which is what an
 * operator or a one-platform deployment wants. Naming some narrows to those:
 * an Android build that names `google_play` should not make the Worker fetch
 * Stripe prices it will never render.
 *
 * Unknown names are dropped rather than refused, so a deployment that has not
 * configured every storefront a client build knows about still serves the ones
 * it has. Naming only unknown storefronts is a real mismatch and says so.
 */
function selectedAdapters(resolved: ResolvedCommerce, requested: string | undefined): CommerceProvider<unknown>[] {
  if (requested === undefined) return [...resolved.providers.values()];
  const keys = requested
    .split(",")
    .map((key) => key.trim())
    .filter((key) => key.length > 0);
  const found = keys.flatMap((key) => {
    const adapter = resolved.providers.get(key);
    return adapter === undefined ? [] : [adapter];
  });
  if (found.length === 0) throw new HttpError(404, `No registered commerce provider among: ${keys.join(", ")}`);
  return found;
}

function offer(ctx: RouteContext, key: string): CommerceOffer {
  const found = commerce(ctx).catalog.offers.find((candidate) => candidate.key === key);
  if (found === undefined) throw new HttpError(404, `Unknown commerce offer: ${key}`);
  return found;
}

function registeredProduct(offer: CommerceOffer, providerKey: string): string {
  const providerReference = offer.providerReferences[providerKey];
  if (providerReference === undefined) throw new HttpError(404, `Offer ${offer.key} is unavailable from ${providerKey}`);
  return providerReference;
}

/** A purchase is durable value, and a guest account can be lost with the
 * install: buying on one would be buying something that may not survive. */
const PURCHASES_NEED_AN_ACCOUNT = "Purchases require a recoverable account";

function trustedReturnUrl(ctx: RouteContext, env: unknown, requestUrl: string, value: string): string {
  const target = new URL(value);
  const requestOrigin = new URL(requestUrl).origin;
  if ((target.protocol !== "https:" && target.protocol !== "http:") || (target.origin !== requestOrigin && !ctx.clientOrigins(env).includes(target.origin))) {
    throw new HttpError(400, "returnUrl must use this deployment or a trusted client origin");
  }
  return target.toString();
}

async function providerCall<T>(message: string, call: () => Promise<T>): Promise<T> {
  try {
    return await call();
  } catch (error) {
    if (error instanceof HttpError) throw error;
    // The provider answered and the answer will not change: a conflict with
    // what the engine accepts, not a provider failure worth retrying.
    if (error instanceof ProviderRefusal) throw new HttpError(409, error.message, "purchaseConflict");
    throw new HttpError(502, message);
  }
}

async function snapshot(ctx: RouteContext, env: unknown, userId: string) {
  const resolved = commerce(ctx);
  const value = (await readEffectiveAccess(ctx.d1(env), resolved.catalog, userId, resolved.now())).snapshot;
  return {
    ...value,
    limits: value.limits.map((limit) => ({
      metric: limit.metric,
      maximum: limit.maximum === "noCommercialLimit" ? null : limit.maximum,
      noCommercialLimit: limit.maximum === "noCommercialLimit",
      period: limit.period?.kind ?? null,
      used: limit.used,
      remaining: limit.remaining,
      resetsAt: limit.resetsAt,
    })),
  };
}

async function claim(ctx: RouteContext, env: unknown, accountId: string, body: z.infer<typeof claimBodyShape>): Promise<void> {
  const resolved = commerce(ctx);
  const selectedOffer = offer(ctx, body.offerKey);
  const adapter = provider(ctx, body.provider);
  const expectedProviderReference = registeredProduct(selectedOffer, adapter.key);
  const observedAt = resolved.now();
  const transaction = await providerCall(`The ${adapter.key} provider could not verify this purchase`, async () => await adapter.verifyClaim(env, { accountId, expectedProviderReference, evidence: body.evidence }));
  const reference = await recordVerifiedTransaction(ctx.d1(env), {
    catalog: resolved.catalog,
    provider: adapter.key,
    accountId,
    transaction,
    now: resolved.now(),
    observedAt,
    clientClaim: true,
  });
  if (transaction.state === "pending") throw new HttpError(409, "The purchase is still pending", "purchasePending");
  await providerCall(`The ${adapter.key} provider could not acknowledge this purchase`, async () => await acknowledgeIfNeeded(ctx.d1(env), adapter, env, reference, resolved.now));
}

export function registerCommerceRoutes(app: EngineApp, ctx: RouteContext): void {
  app.openapi(
    createRoute({
      method: "get",
      path: "/commerce/catalog",
      operationId: "getCommerceCatalog",
      tags: ["Commerce"],
      request: { query: z.object({ provider: z.string().min(1).optional() }) },
      responses: { 200: { content: { "application/json": { schema: commerceCatalogShape } }, description: "Registered offers and storefront products" }, ...commerceErrors },
    }),
    async (c) => {
      const resolved = commerce(ctx);
      // A client can buy through exactly the storefronts its build ships an
      // adapter for, and naming them here is how it says so. Every other
      // provider's `products` call is a round trip to a payment API for a price
      // this caller can never display, on a request a player is waiting for.
      const adapters = selectedAdapters(resolved, c.req.valid("query").provider);
      const productDetails = new Map<string, { displayPrice: string; currencyCode?: string }>();
      await Promise.all(
        adapters.map(async (adapter) => {
          if (adapter.products === undefined) return;
          const ids = resolved.catalog.offers.flatMap((item) => (item.providerReferences[adapter.key] === undefined ? [] : [item.providerReferences[adapter.key]]));
          const products = await providerCall(`The ${adapter.key} provider could not load its products`, async () => (await adapter.products?.(c.env, ids)) ?? []);
          for (const item of products) productDetails.set(`${adapter.key}:${item.providerReference}`, item);
        }),
      );
      const visible = new Set(adapters.map((adapter) => adapter.key));
      return c.json(
        {
          offers: resolved.catalog.offers.map((item) => ({
            key: item.key,
            name: item.name,
            description: item.description,
            kind: item.kind,
            entitlements: [...item.entitlements],
            repeatable: item.repeatable === true,
            // The offer itself is always listed. An empty `products` is a
            // truthful "not purchasable from here", which a store screen can
            // show as such; hiding the offer would make it unexplainable.
            products: Object.entries(item.providerReferences).flatMap(([providerKey, providerReference]) => {
              if (!visible.has(providerKey)) return [];
              const detail = productDetails.get(`${providerKey}:${providerReference}`);
              return [{ provider: providerKey, providerReference, displayPrice: detail?.displayPrice ?? null, currencyCode: detail?.currencyCode ?? null }];
            }),
          })),
        },
        200,
      );
    },
  );

  app.openapi(
    createRoute({ method: "get", path: "/commerce/access", operationId: "getCommerceAccess", tags: ["Commerce"], responses: { 200: { content: { "application/json": { schema: accessSnapshotShape } }, description: "Effective entitlements, capabilities, content, and limits" }, ...commerceErrors } }),
    async (c) => c.json(await snapshot(ctx, c.env, c.var.auth.user.id), 200),
  );

  app.openapi(
    createRoute({
      method: "post",
      path: "/commerce/claims",
      operationId: "claimCommercePurchase",
      tags: ["Commerce"],
      request: { body: { content: { "application/json": { schema: claimBodyShape } }, required: true } },
      responses: { 200: { content: { "application/json": { schema: accessSnapshotShape } }, description: "Purchase verified and effective access refreshed" }, ...commerceErrors },
    }),
    async (c) => {
      requireRegistered(c.var.auth.claims, PURCHASES_NEED_AN_ACCOUNT);
      await claim(ctx, c.env, c.var.auth.user.id, c.req.valid("json"));
      return c.json(await snapshot(ctx, c.env, c.var.auth.user.id), 200);
    },
  );

  app.openapi(
    createRoute({
      method: "post",
      path: "/commerce/restore",
      operationId: "restoreCommercePurchases",
      tags: ["Commerce"],
      request: { body: { content: { "application/json": { schema: restoreBodyShape } }, required: true } },
      responses: { 200: { content: { "application/json": { schema: accessSnapshotShape } }, description: "Submitted purchases restored and effective access refreshed" }, ...commerceErrors },
    }),
    async (c) => {
      requireRegistered(c.var.auth.claims, PURCHASES_NEED_AN_ACCOUNT);
      for (const item of c.req.valid("json").claims) await claim(ctx, c.env, c.var.auth.user.id, item);
      return c.json(await snapshot(ctx, c.env, c.var.auth.user.id), 200);
    },
  );

  app.openapi(
    createRoute({
      method: "post",
      path: "/commerce/checkout",
      operationId: "createCommerceCheckout",
      tags: ["Commerce"],
      request: { body: { content: { "application/json": { schema: checkoutBodyShape } }, required: true } },
      responses: { 200: { content: { "application/json": { schema: urlShape } }, description: "Provider-hosted checkout URL" }, ...commerceErrors },
    }),
    async (c) => {
      requireRegistered(c.var.auth.claims, PURCHASES_NEED_AN_ACCOUNT);
      const body = c.req.valid("json");
      const selectedOffer = offer(ctx, body.offerKey);
      const adapter = provider(ctx, body.provider);
      const createCheckout = adapter.createCheckout?.bind(adapter);
      if (createCheckout === undefined) throw new HttpError(400, `${adapter.key} checkout is launched by its client SDK`);
      const accountId = c.var.auth.user.id;
      const d1 = ctx.d1(c.env);
      const now = commerce(ctx).now;
      const returnUrl = trustedReturnUrl(ctx, c.env, c.req.url, body.returnUrl);
      const providerAccountId = await readProviderAccount(d1, adapter.key, accountId);
      const checkout = await reserveCheckout(d1, {
        provider: adapter.key,
        accountId,
        operationId: body.operationId,
        offer: selectedOffer,
        request: {
          returnUrl,
          providerReference: registeredProduct(selectedOffer, adapter.key),
          offer: selectedOffer,
          ...(providerAccountId === undefined ? {} : { providerAccountId }),
        },
        now: now(),
      });
      const request = checkout.request;
      trustedReturnUrl(ctx, c.env, c.req.url, request.returnUrl);
      let result = checkout.result;
      if (result === null) {
        // Reuse the original inputs even if the customer binding has changed.
        const retryable = adapter.retryCheckout === true;
        const leaseUntil = await acquireCheckout(d1, checkout, now(), retryable);
        try {
          const response = await providerCall(`The ${adapter.key} provider could not create checkout`, () =>
            createCheckout(c.env, {
              accountId,
              offer: request.offer,
              providerReference: request.providerReference,
              returnUrl: request.returnUrl,
              operationId: checkout.id,
              expiresAt: checkout.expiresAt,
              ...(request.providerAccountId === undefined ? {} : { providerAccountId: request.providerAccountId }),
            }),
          );
          result = await finishCheckout(d1, checkout, leaseUntil, response, now());
        } catch (error) {
          if (retryable) await releaseCheckout(d1, checkout.id, leaseUntil);
          throw error;
        }
      }
      // The provider result is durable, so a failed binding can be retried
      // without asking the provider to create another checkout.
      if (result.providerAccountId !== undefined) {
        await recordProviderAccount(d1, adapter.key, accountId, result.providerAccountId, now());
      }
      return c.json({ url: result.url }, 200);
    },
  );

  app.openapi(
    createRoute({
      method: "post",
      path: "/commerce/management",
      operationId: "createCommerceManagement",
      tags: ["Commerce"],
      request: { body: { content: { "application/json": { schema: managementBodyShape } }, required: true } },
      responses: { 200: { content: { "application/json": { schema: urlShape } }, description: "Provider-hosted subscription management URL" }, ...commerceErrors },
    }),
    async (c) => {
      requireRegistered(c.var.auth.claims, PURCHASES_NEED_AN_ACCOUNT);
      const body = c.req.valid("json");
      const adapter = provider(ctx, body.provider);
      if (adapter.management === undefined) throw new HttpError(400, `${adapter.key} does not expose hosted management`);
      const returnUrl = trustedReturnUrl(ctx, c.env, c.req.url, body.returnUrl);
      const providerAccountId = await readProviderAccount(ctx.d1(c.env), adapter.key, c.var.auth.user.id);
      if (providerAccountId === undefined) throw new HttpError(409, `This account has no ${adapter.key} customer to manage`, "purchaseConflict");
      return c.json(await providerCall(`The ${adapter.key} provider could not create management`, async () => (await adapter.management?.(c.env, c.var.auth.user.id, providerAccountId, returnUrl)) as { url: string }), 200);
    },
  );
}

/** Provider-authenticated notification surface, mounted outside session authentication. */
export function registerCommerceWebhookRoutes(app: EngineApp, ctx: RouteContext): void {
  app.post("/:provider/webhook", async (c) => {
    const resolved = commerce(ctx);
    const adapter = provider(ctx, c.req.param("provider"));
    if (adapter.verifyWebhook === undefined) {
      throw new HttpError(404, `The ${adapter.key} provider has no webhook`);
    }
    const observedAt = resolved.now();
    const event = await providerCall(`The ${adapter.key} webhook could not be verified`, async () => {
      try {
        return (await adapter.verifyWebhook?.(c.env, c.req.raw)) ?? null;
      } catch (error) {
        // Authentic, understood, and never acceptable. Answering with an
        // error would have the provider resend it for days to the same
        // refusal, so it is accepted and left for the operator in the log.
        if (!(error instanceof ProviderRefusal)) throw error;
        console.warn(`commerce: ${adapter.key} notification refused: ${error.message}`);
        return null;
      }
    });
    // An authentic notification about no purchase: nothing to record.
    if (event === null) return c.body(null, 204);
    const reference = await recordVerifiedEvent(ctx.d1(c.env), {
      catalog: resolved.catalog,
      provider: adapter.key,
      event,
      now: resolved.now(),
      observedAt,
    });
    if (reference !== null) {
      await providerCall(`The ${adapter.key} provider could not acknowledge this purchase`, async () => await acknowledgeIfNeeded(ctx.d1(c.env), adapter, c.env, reference, resolved.now));
    }
    return c.body(null, 204);
  });
}
