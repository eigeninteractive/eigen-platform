/** Commerce contract tests through the deployed Worker shape. */

import { createExecutionContext, waitOnExecutionContext } from "cloudflare:test";
import { env, exports } from "cloudflare:workers";
import { and, eq } from "drizzle-orm";
import { describe, expect, it } from "vitest";
import { ErasedAccountError, recordProviderAccount } from "../src/commerce/ledger.js";
import type { CommerceProvider, CreateCheckoutInput } from "../src/commerce/types.js";
import { orm } from "../src/d1/orm.js";
import { bots, commerceEvents, commerceProviderAccounts, commerceTransactions, commerceUsage, entitlementGrants, gameContent } from "../src/d1/schema.js";
import { createWorker } from "../src/engine.js";
import { testBearer as bearer, fakeCommerceProvider, testMutationHeaders as mutationHeaders, testFirebaseAdmin, testVerifier } from "../src/testing.js";
import worker, { commerceProvider, contentForCreateArguments, productLookups, testGame } from "./worker.js";

const db = orm(env.DB);
const uid = (tag: string) => `${tag}-${crypto.randomUUID()}`;

async function webhookRequest(init: { method: string; headers: Record<string, string>; body: string }) {
  const ctx = createExecutionContext();
  if (!worker.fetch) throw new Error("missing handler");
  const response = await worker.fetch(new Request("https://x/api/commerce/fake/webhook", init), env, ctx);
  await waitOnExecutionContext(ctx);
  return response;
}

async function api(userId: string, method: string, path: string, body?: unknown, anonymous = false): Promise<Response> {
  return await exports.default.fetch(`https://x/api/engine${path}`, {
    method,
    headers: method === "GET" ? await bearer({ uid: userId, anonymous }) : await mutationHeaders({ uid: userId, anonymous }),
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
}

async function json<T>(response: Response, status = 200): Promise<T> {
  expect(response.status).toBe(status);
  return (await response.json()) as T;
}

/**
 * An account a webhook is allowed to name.
 *
 * A provider learns an account id when an authenticated caller opens a
 * checkout, so by the time it notifies anyone the account exists — and the
 * ledger refuses to write for one that does not, so that an erasure is not
 * undone by a notification weeks later. Any authenticated request provisions
 * it, which is how a real client gets there too.
 */
async function provisioned(userId: string): Promise<string> {
  expect((await api(userId, "GET", "/commerce/access")).status).toBe(200);
  return userId;
}

function evidence(accountId: string, transactionId: string, providerReference: string, overrides: Record<string, unknown> = {}) {
  return { accountId, transactionId, providerReference, ...overrides };
}

function checkoutHarness(createCheckout: NonNullable<CommerceProvider<unknown>["createCheckout"]>, retryCheckout: boolean) {
  let now = Date.now();
  let clientOrigins: readonly string[] = [];
  const store = "checkout_test";
  const fake = fakeCommerceProvider([{ providerReference: "supporter_once", displayPrice: "$4.99" }], () => now, store);
  const other = fakeCommerceProvider([{ providerReference: "supporter_once", displayPrice: "$4.99" }], () => now, "checkout_other");
  const engine = createWorker(
    {
      gameModule: testGame,
      appName: "Checkout Test",
      d1: (workerEnv: Cloudflare.Env) => workerEnv.DB,
      gameDO: (workerEnv: Cloudflare.Env) => workerEnv.GAME_DO,
      clientOrigins: () => clientOrigins,
      commerce: {
        now: () => now,
        catalog: {
          free: {},
          entitlements: [{ key: "supporter" }],
          offers: [{ key: "supporter", name: "Supporter", description: "", kind: "oneTime", entitlements: ["supporter"], providerReferences: { [store]: "supporter_once", [other.key]: "supporter_once" } }],
        },
        providers: [{ ...fake, createCheckout, retryCheckout }, other],
      },
    },
    { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin },
  );
  const accountId = uid("reservation");
  return {
    accountId,
    store,
    other,
    setClientOrigins: (origins: readonly string[]) => {
      clientOrigins = origins;
    },
    setTime: (instant: number) => {
      now = instant;
    },
    checkout: async (operationId = crypto.randomUUID(), provider = store, returnUrl = "https://checkout.test/store") =>
      (await engine.fetch?.(
        new Request("https://checkout.test/api/engine/commerce/checkout", {
          method: "POST",
          headers: await mutationHeaders({ uid: accountId }),
          body: JSON.stringify({ provider, offerKey: "supporter", operationId, returnUrl }),
        }),
        env,
        {} as ExecutionContext,
      )) as Response,
  };
}

describe("checkout reservations", () => {
  const hosted = (input: CreateCheckoutInput) => ({ url: `https://payments.test/session/${input.operationId}`, expiresAt: input.expiresAt });

  it("allows one provider call while two tabs try the same offer", async () => {
    const entered = Promise.withResolvers<void>();
    const unblock = Promise.withResolvers<void>();
    const calls: CreateCheckoutInput[] = [];
    const harness = checkoutHarness(async (_env, input) => {
      calls.push(input);
      entered.resolve();
      await unblock.promise;
      return hosted(input);
    }, true);
    const first = harness.checkout();
    await entered.promise;
    try {
      expect(await json(await harness.checkout(), 409)).toMatchObject({ code: "purchasePending" });
      expect(await json(await harness.checkout(crypto.randomUUID(), harness.other.key), 409)).toMatchObject({ code: "purchaseConflict" });
      expect(harness.other.checkouts).toHaveLength(0);
    } finally {
      unblock.resolve();
    }
    const result = await json(await first);
    expect(await json(await harness.checkout())).toEqual(result);
    expect(calls).toHaveLength(1);
  });

  it("replays the same provider request after losing the response", async () => {
    const sessions = new Map<string, ReturnType<typeof hosted>>();
    const calls: CreateCheckoutInput[] = [];
    const harness = checkoutHarness(async (_env, input) => {
      calls.push(input);
      const existing = sessions.get(input.operationId);
      if (existing !== undefined) return existing;
      sessions.set(input.operationId, hosted(input));
      throw new Error("Timed out after the storefront accepted the request");
    }, true);

    expect((await harness.checkout()).status).toBe(502);
    const result = await json(await harness.checkout(crypto.randomUUID(), undefined, "https://checkout.test/new-return"));
    expect(result).toMatchObject({ url: sessions.values().next().value?.url });
    expect(calls).toHaveLength(2);
    expect(calls[1]).toEqual(calls[0]);
    expect(sessions.size).toBe(1);
  });

  it("refuses to reuse a URL if its original return origin is no longer trusted", async () => {
    const harness = checkoutHarness(async (_env, input) => hosted(input), true);
    const originalOrigin = "https://previous-client.test";
    harness.setClientOrigins([originalOrigin]);
    expect((await harness.checkout(crypto.randomUUID(), undefined, `${originalOrigin}/store`)).status).toBe(200);

    harness.setClientOrigins([]);
    expect((await harness.checkout()).status).toBe(400);
  });

  it("persists the hosted result when recording its customer binding fails", async () => {
    const bindingId = crypto.randomUUID();
    const customer = crypto.randomUUID();
    let calls = 0;
    const harness = checkoutHarness(async (_env, input) => {
      calls++;
      return { ...hosted(input), providerAccountId: customer };
    }, false);
    await provisioned(harness.accountId);
    await db.insert(commerceProviderAccounts).values({
      id: bindingId,
      provider: harness.store,
      userId: harness.accountId,
      providerAccountId: "different-customer",
      createdAt: Date.now(),
      updatedAt: Date.now(),
    });

    expect(await json(await harness.checkout(), 409)).toMatchObject({ code: "purchaseConflict" });
    await db.delete(commerceProviderAccounts).where(eq(commerceProviderAccounts.id, bindingId));
    expect((await harness.checkout()).status).toBe(200);
    expect(calls).toBe(1);
  });

  it("takes over an expired attempt lease with the same provider operation", async () => {
    const entered = Promise.withResolvers<CreateCheckoutInput>();
    const unblock = Promise.withResolvers<void>();
    const calls: CreateCheckoutInput[] = [];
    const harness = checkoutHarness(async (_env, input) => {
      calls.push(input);
      if (calls.length === 1) {
        entered.resolve(input);
        await unblock.promise;
      }
      return hosted(input);
    }, true);
    const first = harness.checkout();
    const original = await entered.promise;
    // Simulate an attempt that outlives its lease, well before session expiry.
    harness.setTime(original.expiresAt - 59 * 60 * 1000);
    try {
      expect(await json(await harness.checkout())).toEqual({ url: hosted(original).url });
    } finally {
      unblock.resolve();
    }
    expect((await first).status).toBe(409);
    expect(calls).toEqual([original, original]);
    expect(await json(await harness.checkout())).toEqual({ url: hosted(original).url });
  });

  it("waits out an ambiguous request when the storefront cannot replay it", async () => {
    const calls: CreateCheckoutInput[] = [];
    const harness = checkoutHarness(async (_env, input) => {
      calls.push(input);
      if (calls.length === 1) throw new Error("Storefront timed out");
      return hosted(input);
    }, false);
    const operationId = crypto.randomUUID();
    expect((await harness.checkout(operationId)).status).toBe(502);
    expect(await json(await harness.checkout(), 409)).toMatchObject({ code: "purchasePending" });
    expect(calls).toHaveLength(1);

    harness.setTime(calls[0]?.expiresAt as number);
    expect(await json(await harness.checkout(operationId), 409)).toMatchObject({ code: "purchaseConflict" });
    expect((await harness.checkout()).status).toBe(200);
    expect(calls).toHaveLength(2);
    expect(calls[1]?.operationId).not.toBe(calls[0]?.operationId);
  });
});

describe("commerce catalog and access", () => {
  it("publishes stable offers with provider-localized price data", async () => {
    const response = await json<{
      offers: {
        key: string;
        kind: string;
        products: { provider: string; providerReference: string; displayPrice: string; currencyCode: string }[];
      }[];
    }>(await api(uid("catalog"), "GET", "/commerce/catalog"));

    expect(response.offers).toEqual(
      expect.arrayContaining([
        expect.objectContaining({
          key: "supporter",
          kind: "oneTime",
          products: [
            {
              provider: "fake",
              providerReference: "supporter_once",
              displayPrice: "$4.99",
              currencyCode: "USD",
            },
            {
              provider: "fake_web",
              providerReference: "supporter_web",
              displayPrice: "$5.49",
              currencyCode: "USD",
            },
          ],
        }),
        expect.objectContaining({ key: "pro_monthly", kind: "subscription" }),
      ]),
    );
  });

  it("consults only the storefronts the caller can buy through", async () => {
    productLookups.length = 0;
    const response = await json<{ offers: { key: string; products: { provider: string }[] }[] }>(await api(uid("narrow"), "GET", "/commerce/catalog?provider=fake_web"));

    // Every other storefront's price lookup is a round trip to a payment API,
    // for a number this caller could not render, on a request a player waits on.
    expect(productLookups).toEqual(["fake_web"]);
    const supporter = response.offers.find((offer) => offer.key === "supporter");
    expect(supporter?.products.map((product) => product.provider)).toEqual(["fake_web"]);
    // The offer is still listed with nothing to buy it by, which a store screen
    // can explain. Hiding it would make it unexplainable.
    const pro = response.offers.find((offer) => offer.key === "pro_monthly");
    expect(pro?.products).toEqual([]);
  });

  it("serves the storefronts it has when a build names one it does not", async () => {
    productLookups.length = 0;
    const response = await json<{ offers: { key: string; products: { provider: string }[] }[] }>(await api(uid("partial"), "GET", "/commerce/catalog?provider=fake,apple_app_store"));

    // A build that knows about a storefront this deployment has not configured
    // should still be able to sell through the ones it has.
    expect(productLookups).toEqual(["fake"]);
    expect(response.offers.find((offer) => offer.key === "supporter")?.products.map((product) => product.provider)).toEqual(["fake"]);
  });

  it("says so when it has none of the storefronts a build named", async () => {
    // Silently returning an empty storefront would look like "nothing is for
    // sale" rather than "this deployment and this build disagree".
    const response = await api(uid("mismatch"), "GET", "/commerce/catalog?provider=apple_app_store");
    expect(response.status).toBe(404);
  });

  it("returns the free profile before any purchase", async () => {
    const access = await json<{
      entitlements: unknown[];
      permissions: { kind: string; access?: string }[];
      content: unknown[];
      limits: unknown[];
    }>(await api(uid("free"), "GET", "/commerce/access"));

    expect(access.entitlements).toEqual([]);
    expect(access.content).toEqual([]);
    expect(access.limits).toEqual([]);
    expect(access.permissions).toEqual(
      expect.arrayContaining([
        { kind: "game.create", access: "public" },
        { kind: "game.create", access: "friends" },
        { kind: "game.create", access: "private" },
      ]),
    );
  });

  it("keeps commerce self-service reachable behind paid app access", async () => {
    const gated = createWorker(
      {
        gameModule: testGame,
        appName: "Gated Test",
        d1: (workerEnv: Cloudflare.Env) => workerEnv.DB,
        gameDO: (workerEnv: Cloudflare.Env) => workerEnv.GAME_DO,
        commerce: {
          catalog: {
            free: {},
            entitlements: [{ key: "full", permissions: [{ kind: "app.access" }] }],
            offers: [{ key: "full", name: "Full game", description: "Application access", kind: "oneTime", entitlements: ["full"], providerReferences: { fake: "full_once" } }],
          },
          providers: [fakeCommerceProvider([{ providerReference: "full_once", displayPrice: "$4.99" }])],
        },
      },
      {
        auth: testVerifier(),
        firebaseAdmin: () => testFirebaseAdmin,
      },
    );
    const accountId = uid("app-gate");
    const fetch = async (method: string, path: string, body?: unknown) =>
      await gated.fetch?.(
        new Request(`https://gated.test/api/engine${path}`, {
          method,
          headers: method === "GET" ? await bearer({ uid: accountId }) : await mutationHeaders({ uid: accountId }),
          ...(body === undefined ? {} : { body: JSON.stringify(body) }),
        }),
        env,
        {} as ExecutionContext,
      );

    expect((await fetch("GET", "/me"))?.status).toBe(403);
    expect((await fetch("GET", "/commerce/access"))?.status).toBe(200);
    const deletionAccount = uid("app-gate-delete");
    const deletion = await gated.fetch?.(
      new Request("https://gated.test/api/engine/me", {
        method: "DELETE",
        headers: await mutationHeaders({ uid: deletionAccount }),
      }),
      env,
      {} as ExecutionContext,
    );
    expect(deletion?.status).toBe(204);
    expect(
      (
        await fetch("POST", "/commerce/claims", {
          provider: "fake",
          offerKey: "full",
          evidence: evidence(accountId, crypto.randomUUID(), "full_once"),
        })
      )?.status,
    ).toBe(200);
    expect((await fetch("GET", "/me"))?.status).toBe(200);
  });
});

describe("purchase claims", () => {
  it("requires a recoverable account", async () => {
    const accountId = uid("guest");
    const response = await api(
      accountId,
      "POST",
      "/commerce/claims",
      {
        provider: "fake",
        offerKey: "supporter",
        evidence: evidence(accountId, crypto.randomUUID(), "supporter_once"),
      },
      true,
    );
    expect(response.status).toBe(403);
    expect(await response.json()).toMatchObject({ code: "registrationRequired" });
  });

  it("activates a verified one-time purchase idempotently", async () => {
    const accountId = uid("supporter");
    const transactionId = crypto.randomUUID();
    const body = {
      provider: "fake",
      offerKey: "supporter",
      evidence: evidence(accountId, transactionId, "supporter_once"),
    };

    for (let attempt = 0; attempt < 2; attempt++) {
      const access = await json<{
        entitlements: { key: string }[];
        content: { collection: string; id: string }[];
      }>(await api(accountId, "POST", "/commerce/claims", body));
      expect(access.entitlements).toEqual([expect.objectContaining({ key: "supporter" })]);
      expect(access.content).toContainEqual({ collection: "board_theme", id: "supporter_gold" });
    }

    const transactions = await db
      .select()
      .from(commerceTransactions)
      .where(and(eq(commerceTransactions.provider, "fake"), eq(commerceTransactions.providerTransactionId, transactionId)))
      .all();
    expect(transactions).toHaveLength(1);
    const grants = await db
      .select()
      .from(entitlementGrants)
      .where(eq(entitlementGrants.sourceTransactionId, transactions[0]?.id as string))
      .all();
    expect(grants).toHaveLength(1);
  });

  it("converges concurrent duplicate claims without a unique-race failure", async () => {
    const accountId = uid("concurrent-supporter");
    const transactionId = crypto.randomUUID();
    const body = {
      provider: "fake",
      offerKey: "supporter",
      evidence: evidence(accountId, transactionId, "supporter_once"),
    };
    const responses = await Promise.all([api(accountId, "POST", "/commerce/claims", body), api(accountId, "POST", "/commerce/claims", body)]);
    expect(responses.map((response) => response.status)).toEqual([200, 200]);
    expect(await db.select().from(commerceTransactions).where(eq(commerceTransactions.providerTransactionId, transactionId)).all()).toHaveLength(1);
  });

  it("keeps pending purchases inactive and later applies their verified update", async () => {
    const accountId = uid("pending");
    const transactionId = crypto.randomUUID();
    const pending = await api(accountId, "POST", "/commerce/claims", {
      provider: "fake",
      offerKey: "pro_monthly",
      evidence: evidence(accountId, transactionId, "pro_monthly", {
        state: "pending",
      }),
    });
    expect(pending.status).toBe(409);
    expect(await pending.json()).toMatchObject({ code: "purchasePending" });

    const before = await json<{ entitlements: { key: string }[] }>(await api(accountId, "GET", "/commerce/access"));
    expect(before.entitlements).toEqual([]);

    const now = Date.now();
    const active = await json<{
      entitlements: { key: string; validUntil: number }[];
      permissions: { kind: string }[];
      limits: { metric: string; resetsAt: number }[];
    }>(
      await api(accountId, "POST", "/commerce/claims", {
        provider: "fake",
        offerKey: "pro_monthly",
        evidence: evidence(accountId, transactionId, "pro_monthly", {
          state: "active",
          validFrom: now,
          validUntil: now + 30 * 24 * 60 * 60 * 1000,
        }),
      }),
    );
    expect(active.entitlements).toEqual([expect.objectContaining({ key: "pro" })]);
    expect(active.permissions).toContainEqual({ kind: "content.use", collection: "test_variant", id: "supporter_mode" });
    expect(active.limits).toEqual([
      expect.objectContaining({
        metric: "bot.game.success",
        maximum: 100,
        used: 0,
        remaining: 100,
        resetsAt: now + 30 * 24 * 60 * 60 * 1000,
      }),
    ]);
  });

  it("does not let a verified transaction move to another account", async () => {
    const first = uid("owner");
    const second = uid("other");
    const transactionId = crypto.randomUUID();
    await json(
      await api(first, "POST", "/commerce/claims", {
        provider: "fake",
        offerKey: "supporter",
        evidence: evidence(first, transactionId, "supporter_once"),
      }),
    );

    const response = await api(second, "POST", "/commerce/claims", {
      provider: "fake",
      offerKey: "supporter",
      evidence: evidence(second, transactionId, "supporter_once"),
    });
    expect(response.status).toBe(409);
    expect(await response.json()).toMatchObject({ code: "purchaseConflict" });
  });

  it("grants what the provider verified, not the offer the claim named", async () => {
    // A store SDK may not know which offer it sold -- Play reports a
    // subscription's product, never its base plan -- so the claim's offer only
    // steers verification, and the provider's answer is what is recorded.
    const accountId = uid("misnamed");
    const transactionId = crypto.randomUUID();
    const access = await json<{ entitlements: { key: string }[] }>(
      await api(accountId, "POST", "/commerce/claims", {
        provider: "fake",
        offerKey: "supporter",
        evidence: evidence(accountId, transactionId, "pro_monthly", { kind: "subscription", validUntil: Date.now() + 30 * 24 * 60 * 60 * 1000 }),
      }),
    );
    expect(access.entitlements).toEqual([expect.objectContaining({ key: "pro" })]);
    expect(await db.select().from(commerceTransactions).where(eq(commerceTransactions.providerTransactionId, transactionId)).get()).toMatchObject({ offerKey: "pro_monthly" });
  });

  it("maps unverifiable client evidence to a provider failure", async () => {
    const accountId = uid("invalid");
    const response = await api(accountId, "POST", "/commerce/claims", {
      provider: "fake",
      offerKey: "supporter",
      evidence: { accountId, transactionId: crypto.randomUUID(), providerReference: "forged" },
    });
    expect(response.status).toBe(502);
  });

  it("restores multiple verified purchases into one effective snapshot", async () => {
    const accountId = uid("restore");
    const now = Date.now();
    const access = await json<{
      entitlements: { key: string }[];
      content: { collection: string; id: string }[];
      permissions: { kind: string }[];
    }>(
      await api(accountId, "POST", "/commerce/restore", {
        claims: [
          {
            provider: "fake",
            offerKey: "supporter",
            evidence: evidence(accountId, crypto.randomUUID(), "supporter_once"),
          },
          {
            provider: "fake",
            offerKey: "pro_monthly",
            evidence: evidence(accountId, crypto.randomUUID(), "pro_monthly", {
              validFrom: now,
              validUntil: now + 100_000,
            }),
          },
        ],
      }),
    );
    expect(access.entitlements.map((item) => item.key).sort()).toEqual(["pro", "supporter"]);
    expect(access.content).toContainEqual({ collection: "board_theme", id: "supporter_gold" });
    expect(access.permissions).toContainEqual({ kind: "content.use", collection: "test_variant", id: "supporter_mode" });
  });

  it("creates hosted URLs only for trusted return origins", async () => {
    const accountId = uid("hosted");
    const checkout = await json<{ url: string }>(
      await api(accountId, "POST", "/commerce/checkout", {
        provider: "fake",
        offerKey: "supporter",
        returnUrl: "https://app.example/store/complete",
        operationId: crypto.randomUUID(),
      }),
    );
    expect(new URL(checkout.url).origin).toBe("https://checkout.example");

    const management = await json<{ url: string }>(
      await api(accountId, "POST", "/commerce/management", {
        provider: "fake",
        returnUrl: "https://x/settings/billing",
      }),
    );
    expect(new URL(management.url).origin).toBe("https://checkout.example");

    const denied = await api(accountId, "POST", "/commerce/checkout", {
      provider: "fake",
      offerKey: "supporter",
      returnUrl: "https://evil.example/phish",
      operationId: crypto.randomUUID(),
    });
    expect(denied.status).toBe(400);
  });

  it("replays one operation identity instead of opening a second session", async () => {
    const accountId = uid("checkout-replay");
    const operationId = crypto.randomUUID();
    const body = { provider: "fake", offerKey: "supporter", returnUrl: "https://app.example/store/complete", operationId };

    const first = await json<{ url: string }>(await api(accountId, "POST", "/commerce/checkout", body));
    const again = await json<{ url: string }>(await api(accountId, "POST", "/commerce/checkout", body));
    expect(again.url).toBe(first.url);

    // Same identity, different intent: refused, rather than quietly charging
    // for something other than what the first attempt opened.
    const changed = await api(accountId, "POST", "/commerce/checkout", { ...body, returnUrl: "https://app.example/store/other" });
    expect(changed.status).toBe(409);
    expect(await changed.json()).toMatchObject({ code: "purchaseConflict" });
  });

  it("reuses an open session for a non-repeatable offer under a new identity", async () => {
    const accountId = uid("checkout-open");
    const body = { provider: "fake", offerKey: "supporter", returnUrl: "https://app.example/store/complete" };

    const first = await json<{ url: string }>(await api(accountId, "POST", "/commerce/checkout", { ...body, operationId: crypto.randomUUID() }));
    // A player who taps buy twice gets the session already waiting for them,
    // not a second one they could pay twice.
    const second = await json<{ url: string }>(await api(accountId, "POST", "/commerce/checkout", { ...body, operationId: crypto.randomUUID() }));
    expect(second.url).toBe(first.url);
  });

  it("refuses checkout for a non-repeatable offer this account already owns", async () => {
    const accountId = uid("checkout-owned");
    await json(
      await api(accountId, "POST", "/commerce/claims", {
        provider: "fake",
        offerKey: "supporter",
        evidence: evidence(accountId, crypto.randomUUID(), "supporter_once"),
      }),
    );

    const denied = await api(accountId, "POST", "/commerce/checkout", {
      provider: "fake",
      offerKey: "supporter",
      returnUrl: "https://app.example/store/complete",
      operationId: crypto.randomUUID(),
    });
    expect(denied.status).toBe(409);
    expect(await denied.json()).toMatchObject({ code: "purchaseConflict" });
  });

  it("binds one provider customer per account and refuses a second", async () => {
    const accountId = uid("checkout-customer");
    await json(
      await api(accountId, "POST", "/commerce/checkout", {
        provider: "fake",
        offerKey: "supporter",
        returnUrl: "https://app.example/store/complete",
        operationId: crypto.randomUUID(),
      }),
    );

    const bound = await db.select().from(commerceProviderAccounts).where(eq(commerceProviderAccounts.userId, accountId)).get();
    expect(bound?.providerAccountId).toBe(`fake:${accountId}`);

    // Management resolves through that binding rather than asking the client.
    const management = await json<{ url: string }>(await api(accountId, "POST", "/commerce/management", { provider: "fake", returnUrl: "https://x/settings/billing" }));
    expect(new URL(management.url).searchParams.get("customer")).toBe(`fake:${accountId}`);

    // A provider that reports a different customer for the same account is a
    // confusion that must not silently rebind a paying user's purchases.
    commerceProvider.reportProviderAccount("fake:someone-else");
    const rebind = await api(accountId, "POST", "/commerce/checkout", {
      provider: "fake",
      offerKey: "pro_monthly",
      returnUrl: "https://app.example/store/complete",
      operationId: crypto.randomUUID(),
    });
    expect(rebind.status).toBe(409);
    expect(await rebind.json()).toMatchObject({ code: "purchaseConflict" });
  });
});

describe("claims the provider refuses", () => {
  it("answers 409, not 502: the provider answered, and asking again will not change it", async () => {
    const accountId = await provisioned(uid("refused"));
    const response = await api(accountId, "POST", "/commerce/claims", { provider: "fake", offerKey: "supporter", evidence: evidence(accountId, crypto.randomUUID(), "supporter_once", { refusal: "holds several products" }) });
    const body = await json<{ code: string; error: string }>(response, 409);
    expect(body).toMatchObject({ code: "purchaseConflict" });
  });
});

describe("provider webhooks", () => {
  it("authenticates in the adapter, deduplicates events, and applies revocation", async () => {
    const accountId = await provisioned(uid("webhook"));
    const transactionId = crypto.randomUUID();
    const eventId = crypto.randomUUID();
    const notification = {
      eventId,
      accountId,
      transactionId,
      providerReference: "supporter_once",
      state: "active",
    };

    for (let attempt = 0; attempt < 2; attempt++) {
      const response = await webhookRequest({
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify(notification),
      });
      expect(response.status).toBe(204);
    }

    const events = await db.select().from(commerceEvents).where(eq(commerceEvents.providerEventId, eventId)).all();
    expect(events).toHaveLength(1);
    expect(events[0]?.processedAt).not.toBeNull();

    const active = await json<{ entitlements: { key: string }[] }>(await api(accountId, "GET", "/commerce/access"));
    expect(active.entitlements).toEqual([expect.objectContaining({ key: "supporter" })]);

    const revoked = await webhookRequest({
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        ...notification,
        eventId: crypto.randomUUID(),
        state: "revoked",
      }),
    });
    expect(revoked.status).toBe(204);
    const after = await json<{ entitlements: unknown[] }>(await api(accountId, "GET", "/commerce/access"));
    expect(after.entitlements).toEqual([]);
  });

  const notify = async (body: Record<string, unknown>) => await webhookRequest({ method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ eventId: crypto.randomUUID(), ...body }) });

  it("answers a notification about no purchase without recording anything", async () => {
    const eventId = crypto.randomUUID();
    expect((await notify({ eventId, ignore: true })).status).toBe(204);
    expect(await db.select().from(commerceEvents).where(eq(commerceEvents.providerEventId, eventId)).all()).toEqual([]);
  });

  it("accepts a notification the provider will never stop refusing, rather than having it resent for days", async () => {
    const transactionId = crypto.randomUUID();
    expect((await notify({ transactionId, providerReference: "supporter_once", refusal: "holds several products" })).status).toBe(204);
    expect(await db.select().from(commerceTransactions).where(eq(commerceTransactions.providerTransactionId, transactionId)).all()).toEqual([]);
  });

  it("attributes a notification that names no account to the account already holding the purchase", async () => {
    const accountId = await provisioned(uid("unnamed"));
    const transactionId = crypto.randomUUID();
    await json(await api(accountId, "POST", "/commerce/claims", { provider: "fake", offerKey: "supporter", evidence: evidence(accountId, transactionId, "supporter_once") }));
    expect((await notify({ transactionId, providerReference: "supporter_once", state: "revoked" })).status).toBe(204);
    expect((await json<{ entitlements: unknown[] }>(await api(accountId, "GET", "/commerce/access"))).entitlements).toEqual([]);
  });

  it("rejects malformed notification evidence without a player session", async () => {
    const response = await webhookRequest({
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ eventId: crypto.randomUUID() }),
    });
    expect(response.status).toBe(502);
  });
});

describe("snapshotted content ownership", () => {
  async function becomeSupporter(accountId: string): Promise<void> {
    await json(
      await api(accountId, "POST", "/commerce/claims", {
        provider: "fake",
        offerKey: "supporter",
        evidence: evidence(accountId, crypto.randomUUID(), "supporter_once"),
      }),
    );
  }

  it("checks creator-owned shared content before game creation", async () => {
    const accountId = uid("variant-owner");
    const body = {
      creationId: crypto.randomUUID(),
      access: "public",
      schemaVersion: 1,
      config: { target: 3, premiumVariant: true },
      minPlayers: 2,
      maxPlayers: 2,
      rated: false,
    };
    const denied = await api(accountId, "POST", "/games", body);
    expect(denied.status).toBe(403);
    expect(await denied.json()).toMatchObject({ code: "contentRequired" });

    await becomeSupporter(accountId);
    expect((await api(accountId, "POST", "/games", body)).status).toBe(201);
  });

  it("checks each-participant content against the immutable game snapshot", async () => {
    const host = uid("content-host");
    const guest = uid("content-guest");
    await becomeSupporter(host);
    const created = await json<{ gameId: string }>(
      await api(host, "POST", "/games", {
        creationId: crypto.randomUUID(),
        access: "public",
        schemaVersion: 1,
        config: { target: 3, participantTheme: true },
        minPlayers: 2,
        maxPlayers: 2,
        rated: false,
      }),
      201,
    );

    const denied = await api(guest, "POST", `/games/${created.gameId}/join`, {
      clientSchemaVersion: 1,
    });
    expect(denied.status).toBe(403);
    expect(await denied.json()).toMatchObject({ code: "contentRequired" });

    await becomeSupporter(guest);
    expect(
      (
        await api(guest, "POST", `/games/${created.gameId}/join`, {
          clientSchemaVersion: 1,
        })
      ).status,
    ).toBe(200);
  });

  it("checks viewer-owned content only when a finished game is replayed", async () => {
    const host = uid("viewer-host");
    const guest = uid("viewer-player");
    const viewer = uid("viewer-reader");
    const created = await json<{ gameId: string }>(
      await api(host, "POST", "/games", {
        creationId: crypto.randomUUID(),
        access: "public",
        schemaVersion: 1,
        config: { target: 3, viewerTheme: true },
        minPlayers: 2,
        maxPlayers: 2,
        rated: false,
      }),
      201,
    );
    await json(await api(guest, "POST", `/games/${created.gameId}/join`, { clientSchemaVersion: 1 }));
    await json(await api(host, "POST", `/games/${created.gameId}/start`, {}));
    await json(await api(host, "POST", `/games/${created.gameId}/action`, { seat: 0, data: { add: 2 }, expectedVersion: 0 }));
    await json(await api(guest, "POST", `/games/${created.gameId}/action`, { seat: 1, data: { add: 2 }, expectedVersion: 1 }));

    await expect.poll(async () => (await api(host, "GET", `/games/${created.gameId}`)).json()).toMatchObject({ status: "finished" });

    const denied = await api(viewer, "GET", `/games/${created.gameId}/frames?from=0&to=10`);
    expect(denied.status).toBe(403);
    expect(await denied.json()).toMatchObject({ code: "contentRequired" });

    await becomeSupporter(viewer);
    expect((await api(viewer, "GET", `/games/${created.gameId}/frames?from=0&to=10`)).status).toBe(200);
  });
});

describe("offline play", () => {
  /** A deployment that meters server creation tightly, so an exemption is
   * visible as an exemption rather than as an absent limit. */
  function meteredEngine() {
    return createWorker(
      {
        gameModule: testGame,
        appName: "Metered Test",
        d1: (workerEnv: Cloudflare.Env) => workerEnv.DB,
        gameDO: (workerEnv: Cloudflare.Env) => workerEnv.GAME_DO,
        commerce: {
          catalog: {
            free: {
              permissions: [
                { kind: "game.create", access: "private" },
                { kind: "bot.use", tier: "standard" },
              ],
              limits: [{ metric: "game.create.success", maximum: 1, period: { kind: "calendarMonth", timezone: "UTC" } }],
            },
            entitlements: [],
            offers: [],
          },
          providers: [fakeCommerceProvider([])],
        },
      },
      { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin },
    );
  }

  const LOCAL_BOT = "offline-exempt-bot";

  it("imports a device's finished game with the creation allowance already spent", async () => {
    await db.insert(bots).values({ id: LOCAL_BOT, username: LOCAL_BOT, displayName: "Local Brain", avatarUrl: null, schemaVersion: 1, type: "local", webhookUrl: null, ratedEligible: false, config: {}, createdAt: Date.now() }).onConflictDoNothing();

    const engine = meteredEngine();
    const accountId = uid("offline-exempt");
    const fetch = async (method: string, path: string, body?: unknown) =>
      await engine.fetch?.(
        new Request(`https://metered.test/api/engine${path}`, {
          method,
          headers: method === "GET" ? await bearer({ uid: accountId }) : await mutationHeaders({ uid: accountId }),
          ...(body === undefined ? {} : { body: JSON.stringify(body) }),
        }),
        env,
        {} as ExecutionContext,
      );

    const onlineBody = { access: "private", schemaVersion: 1, config: { target: 3 }, minPlayers: 2, maxPlayers: 2, rated: false };
    expect((await fetch("POST", "/games", { creationId: crypto.randomUUID(), ...onlineBody }))?.status).toBe(201);

    // The month's one server creation is now spent.
    const exhausted = await fetch("POST", "/games", { creationId: crypto.randomUUID(), ...onlineBody });
    expect(exhausted?.status).toBe(403);
    expect(await exhausted?.json()).toMatchObject({ code: "commercialLimitReached" });

    // The device played this one offline; the allowance it never used cannot
    // retroactively refuse the history. It also takes no creationId: the
    // device's own gameId is the whole identity.
    const imported = await fetch("POST", "/games/local", {
      gameId: crypto.randomUUID(),
      schemaVersion: 1,
      config: { target: 3 },
      minPlayers: 2,
      maxPlayers: 2,
      botIds: [LOCAL_BOT],
      seed: "00112233445566778899aabbccddeeff",
      createdAt: Date.now() - 3_600_000,
    });
    expect(imported?.status).toBe(201);

    // And it consumed nothing: the single row is the online create's.
    const uses = await db.select().from(commerceUsage).where(eq(commerceUsage.userId, accountId)).all();
    expect(uses).toHaveLength(1);
    expect(uses[0]?.metric).toBe("game.create.success");
  });

  it("holds no concurrent slot for a game played on the device", async () => {
    await db.insert(bots).values({ id: LOCAL_BOT, username: LOCAL_BOT, displayName: "Local Brain", avatarUrl: null, schemaVersion: 1, type: "local", webhookUrl: null, ratedEligible: false, config: {}, createdAt: Date.now() }).onConflictDoNothing();

    // Two live games at a time, so the count is small enough to read off.
    const engine = createWorker(
      {
        gameModule: testGame,
        appName: "Capacity Test",
        d1: (workerEnv: Cloudflare.Env) => workerEnv.DB,
        gameDO: (workerEnv: Cloudflare.Env) => workerEnv.GAME_DO,
        commerce: {
          catalog: {
            free: {
              permissions: [
                { kind: "game.create", access: "private" },
                { kind: "bot.use", tier: "standard" },
              ],
              limits: [{ metric: "games.openCreated", maximum: 2, period: { kind: "concurrent" } }],
            },
            entitlements: [],
            offers: [],
          },
          providers: [fakeCommerceProvider([])],
        },
      },
      { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin },
    );
    const accountId = uid("offline-capacity");
    const fetch = async (method: string, path: string, body?: unknown) =>
      await engine.fetch?.(
        new Request(`https://capacity.test/api/engine${path}`, {
          method,
          headers: method === "GET" ? await bearer({ uid: accountId }) : await mutationHeaders({ uid: accountId }),
          ...(body === undefined ? {} : { body: JSON.stringify(body) }),
        }),
        env,
        {} as ExecutionContext,
      );
    const openOnline = async () => await fetch("POST", "/games", { creationId: crypto.randomUUID(), access: "private", schemaVersion: 1, config: { target: 3 }, minPlayers: 2, maxPlayers: 2, rated: false });
    const openSlots = async () => {
      const access = await json<{ limits: { metric: string; used: number; remaining: number | null }[] }>((await fetch("GET", "/commerce/access")) as Response);
      return access.limits.find((limit) => limit.metric === "games.openCreated");
    };

    expect((await openOnline())?.status).toBe(201);
    expect(
      (
        await fetch("POST", "/games/local", {
          gameId: crypto.randomUUID(),
          schemaVersion: 1,
          config: { target: 3 },
          minPlayers: 2,
          maxPlayers: 2,
          botIds: [LOCAL_BOT],
          seed: "00112233445566778899aabbccddeeff",
          createdAt: Date.now() - 3_600_000,
        })
      )?.status,
    ).toBe(201);

    // The imported game is live in D1 and belongs to this account, so a count
    // that asked only "whose games are open" would read two here. It reserved
    // no capacity slot when it was created, so reading it as one spends an
    // allowance nothing is holding.
    expect(await openSlots()).toMatchObject({ used: 1, remaining: 1 });

    // The proof that matters is behavioural: the second server game still fits,
    // and the third still does not.
    expect((await openOnline())?.status).toBe(201);
    expect(await openSlots()).toMatchObject({ used: 2, remaining: 0 });
    const refused = await openOnline();
    expect(refused?.status).toBe(403);
    expect(await refused?.json()).toMatchObject({ code: "commercialLimitReached" });
  });

  it("replays a device's own finished game without charging for the content it used", async () => {
    await db.insert(bots).values({ id: LOCAL_BOT, username: LOCAL_BOT, displayName: "Local Brain", avatarUrl: null, schemaVersion: 1, type: "local", webhookUrl: null, ratedEligible: false, config: {}, createdAt: Date.now() }).onConflictDoNothing();
    const accountId = uid("offline-replay");

    // `viewerTheme` selects viewer-owned content this account does not own. On
    // a server game that refuses the replay with `contentRequired`, which is
    // asserted above; here the same selection must not, because nothing about
    // this game was sold.
    const gameId = crypto.randomUUID();
    expect(
      (
        await api(accountId, "POST", "/games/local", {
          gameId,
          schemaVersion: 1,
          config: { target: 3, viewerTheme: true },
          minPlayers: 2,
          maxPlayers: 2,
          botIds: [LOCAL_BOT],
          seed: "00112233445566778899aabbccddeeff",
          createdAt: Date.now() - 3_600_000,
        })
      ).status,
    ).toBe(201);

    // The snapshot is still written, so this is an exemption from the gate and
    // not an empty record quietly passing it.
    expect(await db.select().from(gameContent).where(eq(gameContent.gameId, gameId)).all()).toEqual([expect.objectContaining({ collection: "board_theme", itemId: "supporter_gold", ownership: "viewer" })]);

    const applied = await json<{ applied: number; session: { status: string } }>(
      await api(accountId, "POST", `/games/${gameId}/local/transitions`, {
        fromVersion: 0,
        transitions: [
          { seat: 0, kind: "game", data: { add: 1 } },
          { seat: 1, kind: "game", data: { add: 1 } },
          { seat: 0, kind: "game", data: { add: 1 } },
        ],
      }),
    );
    expect(applied.session.status).toBe("finished");

    const frames = await json<{ frames: { version: number }[] }>(await api(accountId, "GET", `/games/${gameId}/frames?from=0&to=10`));
    expect(frames.frames.map((frame) => frame.version)).toEqual([0, 1, 2, 3]);
  });
});

describe("bot tiers", () => {
  const PAID_ENGINE = "test-engine-bot";
  const PAID_LOCAL = "tiered-local-bot";
  const UNLISTED = "unlisted-hosted-bot";

  it("publishes every bot's tier, the one seating enforces, and keeps a local bot in the default tier", async () => {
    await db
      .insert(bots)
      .values([
        { id: PAID_ENGINE, username: PAID_ENGINE, displayName: "Engine Bot", avatarUrl: null, schemaVersion: 1, type: "engine", webhookUrl: null, ratedEligible: true, config: {}, createdAt: Date.now() },
        { id: PAID_LOCAL, username: PAID_LOCAL, displayName: "Local Brain", avatarUrl: null, schemaVersion: 1, type: "local", webhookUrl: null, ratedEligible: false, config: {}, createdAt: Date.now() },
        { id: UNLISTED, username: UNLISTED, displayName: "Hosted Bot", avatarUrl: null, schemaVersion: 1, type: "external", webhookUrl: "https://wake.test/unlisted", ratedEligible: false, config: {}, createdAt: Date.now() },
      ])
      .onConflictDoNothing();

    // Every bot botTiers does not list is in the default tier, which the free
    // profile grants; both of these are configured as paid.
    const engine = createWorker(
      {
        gameModule: testGame,
        appName: "Tier Test",
        d1: (workerEnv: Cloudflare.Env) => workerEnv.DB,
        gameDO: (workerEnv: Cloudflare.Env) => workerEnv.GAME_DO,
        commerce: {
          catalog: {
            free: {
              permissions: [
                { kind: "game.create", access: "private" },
                { kind: "bot.use", tier: "standard" },
              ],
            },
            entitlements: [{ key: "pro", permissions: [{ kind: "bot.use", tier: "advanced" }] }],
            offers: [],
            botTiers: { [PAID_ENGINE]: "advanced", [PAID_LOCAL]: "advanced" },
          },
          providers: [fakeCommerceProvider([])],
        },
      },
      { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin },
    );
    const accountId = uid("tiers");
    const fetch = async (method: string, path: string, body?: unknown) =>
      (await engine.fetch?.(
        new Request(`https://tiers.test/api/engine${path}`, {
          method,
          headers: method === "GET" ? await bearer({ uid: accountId }) : await mutationHeaders({ uid: accountId }),
          ...(body === undefined ? {} : { body: JSON.stringify(body) }),
        }),
        env,
        {} as ExecutionContext,
      )) as Response;

    const catalog = await json<{ bots: { id: string; tier: string }[] }>(await fetch("GET", "/bots"));
    expect(catalog.bots.find((bot) => bot.id === PAID_ENGINE)?.tier).toBe("advanced");
    expect(catalog.bots.find((bot) => bot.id === UNLISTED)?.tier).toBe("standard");
    // Configured as paid, but its brain is only on the device and the server
    // never seats it, so a paid tier on it would advertise a price nothing collects.
    expect(catalog.bots.find((bot) => bot.id === PAID_LOCAL)?.tier).toBe("standard");

    // The published tier is the one seating refuses without the grant.
    const refused = await fetch("POST", "/games/solo", { creationId: crypto.randomUUID(), schemaVersion: 1, config: { target: 3 }, minPlayers: 2, maxPlayers: 2, turnSeconds: 60, rated: false, botIds: [PAID_ENGINE] });
    expect(refused.status).toBe(403);
    expect(await refused.json()).toMatchObject({ code: "capabilityRequired", error: "Capability required: bot.use.advanced" });
  });
});

/**
 * The two boundaries commerce must never cross.
 *
 * Both are invariants rather than features, which is why they are tested at
 * all: nothing in the shape of the code stops a later change from quietly
 * violating either, and neither would announce itself when broken.
 */
describe("erasure outlives the provider", () => {
  it("does not let a late notification undo an account deletion", async () => {
    // A cancellation or a final renewal can arrive weeks after the player
    // asked to be forgotten. Writing it would put their user id, and a grant,
    // back into the ledger.
    const accountId = await provisioned(uid("erased"));
    const transactionId = crypto.randomUUID();
    const notify = async (state: string, eventId: string) =>
      await webhookRequest({
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ eventId, accountId, transactionId, providerReference: "supporter_once", state }),
      });

    expect((await notify("active", crypto.randomUUID())).status).toBe(204);
    expect((await api(accountId, "DELETE", "/me")).status).toBe(204);

    await expect(recordProviderAccount(env.DB, "fake", accountId, "late-binding", Date.now())).rejects.toBeInstanceOf(ErasedAccountError);
    const late = await notify("revoked", crypto.randomUUID());
    // Accepted, not refused: a 5xx would have the provider redelivering this
    // for days, and the account is never coming back.
    expect(late.status).toBe(204);

    expect(await db.select().from(entitlementGrants).where(eq(entitlementGrants.userId, accountId)).all()).toEqual([]);
    const transaction = await db.select().from(commerceTransactions).where(eq(commerceTransactions.providerTransactionId, transactionId)).get();
    expect(transaction?.userId).toBeNull();
    expect(transaction?.sealedProviderState).toBeNull();
  });

  it("refuses a first notification for an account that never existed", async () => {
    // The same guard, from the other direction: a webhook naming an unknown
    // account must not conjure a ledger row for it.
    const accountId = uid("never-existed");
    const transactionId = crypto.randomUUID();
    const response = await webhookRequest({
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ eventId: crypto.randomUUID(), accountId, transactionId, providerReference: "supporter_once", state: "active" }),
    });

    expect(response.status).toBe(204);
    expect(await db.select().from(commerceTransactions).where(eq(commerceTransactions.providerTransactionId, transactionId)).all()).toEqual([]);
    expect(await db.select().from(entitlementGrants).where(eq(entitlementGrants.userId, accountId)).all()).toEqual([]);
  });
});

describe("boundaries commerce must not cross", () => {
  it("cannot raise an abuse ceiling, however much the account has paid", async () => {
    const accountId = uid("ceiling");
    const engine = createWorker(
      {
        gameModule: testGame,
        appName: "Ceiling Test",
        d1: (workerEnv: Cloudflare.Env) => workerEnv.DB,
        gameDO: (workerEnv: Cloudflare.Env) => workerEnv.GAME_DO,
        commerce: {
          catalog: {
            // The most generous commercial policy this engine can express.
            free: {
              permissions: [{ kind: "game.create", access: "public" }],
              limits: [{ metric: "game.create.success", maximum: "noCommercialLimit" }],
            },
            entitlements: [],
            offers: [],
          },
          providers: [fakeCommerceProvider([])],
        },
      },
      { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin },
    );

    // A limiter that refuses everything, standing in for an account that has
    // genuinely been hammering the endpoint.
    const refusing = { limit: async () => ({ success: false }) };
    const response = await engine.fetch?.(
      new Request("https://ceiling.test/api/engine/games", {
        method: "POST",
        headers: await mutationHeaders({ uid: accountId }),
        body: JSON.stringify({ creationId: crypto.randomUUID(), access: "public", schemaVersion: 1, config: { target: 3 }, minPlayers: 2, maxPlayers: 2, rated: false }),
      }),
      { ...env, EIGEN_RATE_LIMIT_GAME_CREATE: refusing } as Cloudflare.Env,
      {} as ExecutionContext,
    );

    // `noCommercialLimit` means no PLAN restriction. It has never meant
    // unbounded infrastructure, and a purchase that could buy its way past the
    // abuse limiter would make the limiter worthless.
    expect(response?.status).toBe(429);
    expect(await response?.json()).toMatchObject({ code: "rateLimited" });
  });

  it("expiring an entitlement changes nothing about a game already created under it", async () => {
    const accountId = await provisioned(uid("expiry-holder"));
    const transactionId = crypto.randomUUID();
    const webhook = async (state: string) =>
      await webhookRequest({
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ eventId: crypto.randomUUID(), accountId, transactionId, providerReference: "supporter_once", state }),
      });

    expect((await webhook("active")).status).toBe(204);
    // A game using the paid variant, created while the entitlement was live.
    const created = await json<{ gameId: string }>(
      await api(accountId, "POST", "/games", {
        creationId: crypto.randomUUID(),
        access: "public",
        schemaVersion: 1,
        config: { target: 3, premiumVariant: true },
        minPlayers: 2,
        maxPlayers: 2,
        rated: false,
      }),
      201,
    );

    expect((await webhook("revoked")).status).toBe(204);
    expect((await json<{ entitlements: unknown[] }>(await api(accountId, "GET", "/commerce/access"))).entitlements).toEqual([]);

    // Expiry governs NEW protected operations, never committed history. The
    // game is not cancelled, still reads back, and still carries the content
    // it was created with -- a snapshot, not a live entitlement lookup.
    const game = await json<{ status: string; participants: { userId: string | null }[] }>(await api(accountId, "GET", `/games/${created.gameId}`));
    expect(game.status).toBe("waiting");
    expect(game.participants.map((seat) => seat.userId)).toContain(accountId);

    // What expiry DOES stop is the next one.
    const denied = await api(accountId, "POST", "/games", {
      creationId: crypto.randomUUID(),
      access: "public",
      schemaVersion: 1,
      config: { target: 3, premiumVariant: true },
      minPlayers: 2,
      maxPlayers: 2,
      rated: false,
    });
    expect(denied.status).toBe(403);
    expect(await denied.json()).toMatchObject({ code: "contentRequired" });
  });

  it("mounts no commerce surface, and enforces no commercial policy, when commerce is absent", async () => {
    const accountId = uid("no-commerce");
    const plain = createWorker(
      {
        gameModule: testGame,
        appName: "No Commerce Test",
        d1: (workerEnv: Cloudflare.Env) => workerEnv.DB,
        gameDO: (workerEnv: Cloudflare.Env) => workerEnv.GAME_DO,
      },
      { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin },
    );
    const fetch = async (method: string, path: string, body?: unknown) =>
      await plain.fetch?.(
        new Request(`https://plain.test/api/engine${path}`, {
          method,
          headers: method === "GET" ? await bearer({ uid: accountId }) : await mutationHeaders({ uid: accountId }),
          ...(body === undefined ? {} : { body: JSON.stringify(body) }),
        }),
        env,
        {} as ExecutionContext,
      );

    // Opting out is not a degraded mode: creation works, with no catalog, no
    // provider, and no credential anywhere in the deployment.
    expect((await fetch("POST", "/games", { creationId: crypto.randomUUID(), access: "public", schemaVersion: 1, config: { target: 3 }, minPlayers: 2, maxPlayers: 2, rated: false }))?.status).toBe(201);
    // And the routes are not merely empty, they are absent.
    expect((await fetch("GET", "/commerce/catalog"))?.status).toBe(404);
    expect((await fetch("GET", "/commerce/access"))?.status).toBe(404);
  });

  it("never hands authoritative rules an entitlement, an access decision, or provider state", async () => {
    const accountId = uid("rules-isolation");
    // Give the account real commerce state first, so the assertion is about
    // what the hook is SHOWN rather than about there being nothing to show.
    await json(
      await api(accountId, "POST", "/commerce/claims", {
        provider: "fake",
        offerKey: "supporter",
        evidence: evidence(accountId, crypto.randomUUID(), "supporter_once"),
      }),
    );

    const before = contentForCreateArguments.length;
    await json(
      await api(accountId, "POST", "/games", {
        creationId: crypto.randomUUID(),
        access: "public",
        schemaVersion: 1,
        config: { target: 3, premiumVariant: true },
        minPlayers: 2,
        maxPlayers: 2,
        rated: false,
      }),
      201,
    );

    const seen = contentForCreateArguments.slice(before);
    expect(seen.length).toBeGreaterThan(0);
    for (const argument of seen) {
      // Exactly the validated creation input, and nothing else. A rule that
      // could read a purchase is a rule that can be bought, which is the one
      // thing this whole model refuses to allow.
      expect(Object.keys(argument).sort()).toEqual(["config"]);
    }
  });
});
