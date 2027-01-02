import { env } from "cloudflare:workers";
import { eq } from "drizzle-orm";
import { beforeEach, describe, expect, it } from "vitest";
import { resolveCommerce } from "../src/commerce/catalog.js";
import { recordVerifiedTransaction } from "../src/commerce/ledger.js";
import { RECONCILE_FAILURE_THRESHOLD, reconcileCommerce, recoveryStatus, stalledTransactions } from "../src/commerce/reconcile.js";
import type { ResolvedCommerce } from "../src/commerce/types.js";
import { orm } from "../src/d1/orm.js";
import { commerceTransactions, entitlementGrants, users } from "../src/d1/schema.js";
import { type FakeCommerceProvider, fakeCommerceProvider } from "../src/testing.js";

const db = orm(env.DB);
const uid = (tag: string) => `${tag}-${crypto.randomUUID()}`;

let provider: FakeCommerceProvider;
/** Each test sweeps its own provider, so the queue it reasons about contains
 * only the rows it seeded. The table is shared across the whole suite. */
let providerKey: string;

function commerce(overrides: { now?: () => number } = {}): ResolvedCommerce {
  return resolveCommerce({
    catalog: {
      free: {},
      entitlements: [{ key: "pro" }],
      offers: [{ key: "pro", name: "Pro", description: "Subscription", kind: "subscription", entitlements: ["pro"], providerReferences: { [providerKey]: "pro_monthly" } }],
    },
    providers: [provider],
    ...overrides,
  });
}

/** A subscription row in a state the sweep is interested in. */
async function seed(accountId: string, providerTransactionId: string, createdAt: number, overrides: Partial<typeof commerceTransactions.$inferInsert> = {}): Promise<string> {
  const id = crypto.randomUUID();
  await db.insert(users).values({ id: accountId, username: accountId, displayName: "player", isAnonymous: false, createdAt, updatedAt: createdAt }).onConflictDoNothing();
  await db.insert(commerceTransactions).values({
    id,
    provider: providerKey,
    providerTransactionId,
    userId: accountId,
    providerReference: "pro_monthly",
    offerKey: "pro",
    kind: "subscription",
    state: "active",
    purchasedAt: createdAt,
    validFrom: createdAt,
    validUntil: null,
    sealedProviderState: null,
    acknowledgementState: "notRequired",
    lastReconciledAt: null,
    reconcileAttemptedAt: null,
    nextCheckAt: createdAt,
    reconcileFailures: 0,
    reconcileError: null,
    observedAt: createdAt,
    revision: crypto.randomUUID(),
    createdAt,
    updatedAt: createdAt,
    ...overrides,
  });
  return id;
}

const row = async (providerTransactionId: string) => await db.select().from(commerceTransactions).where(eq(commerceTransactions.providerTransactionId, providerTransactionId)).get();

beforeEach(() => {
  providerKey = `fake-${crypto.randomUUID().slice(0, 8)}`;
  provider = fakeCommerceProvider([{ providerReference: "pro_monthly", displayPrice: "$1.00", currencyCode: "USD", kind: "subscription" }], Date.now, providerKey);
});

describe("reconciliation liveness", () => {
  it("never polls a settled purchase and applies a recovered reversal once", async () => {
    const account = uid("settled");
    const now = Date.now();
    await seed(account, "permanent", now - 999999999, { kind: "oneTime", nextCheckAt: null });
    const resolved = commerce();
    await reconcileCommerce(env.DB, resolved, env);
    expect(provider.refreshes).toEqual([]);
    provider.recovery = { changes: async () => ({ notifications: [{ kind: "void", reference: "permanent", providerEventId: "event" }] }) };
    provider.resolveNotification = async () => ({ reversal: "permanent" });
    await reconcileCommerce(env.DB, resolved, env);
    expect((await row("permanent"))?.state).toBe("revoked");
    expect(provider.refreshes).toEqual([]);
  });

  it("moves past a transaction the provider will never answer for", async () => {
    const account = uid("starve");
    const base = Date.now() - 100_000;
    // Deliberately the older row, so ordering puts it first on the first pass.
    await seed(account, "unanswerable", base);
    await seed(account, "behind", base + 1_000);
    // The provider knows only the second one.
    provider.transactions.set("behind", { state: "active" });

    await reconcileCommerce(env.DB, commerce(), env);
    expect(provider.refreshes).toEqual(["unanswerable", "behind"]);
    expect((await row("behind"))?.lastReconciledAt).not.toBeNull();
    expect((await row("unanswerable"))?.reconcileFailures).toBe(1);
  });

  it("keeps sweeping the rest of a batch when one transaction cannot be applied", async () => {
    const account = uid("partial");
    const base = Date.now() - 100_000;
    await seed(account, "bad-product", base);
    await seed(account, "good", base + 1_000);
    // A product this catalog does not register: the ledger refuses it.
    provider.transactions.set("bad-product", { providerReference: "no_such_product" });
    provider.transactions.set("good", { state: "grace" });

    await reconcileCommerce(env.DB, commerce(), env);

    expect((await row("good"))?.state).toBe("grace");
    expect((await row("bad-product"))?.reconcileFailures).toBe(1);
    expect((await row("bad-product"))?.reconcileError).toContain("not registered");
  });

  it("counts a provider outage against the batch without losing the queue", async () => {
    const account = uid("outage");
    await seed(account, "outage-one", Date.now() - 50_000);
    provider.transactions.set("outage-one", { state: "active" });
    provider.failNextRefresh("provider unavailable");

    const resolved = commerce();
    await reconcileCommerce(env.DB, resolved, env);
    expect((await row("outage-one"))?.reconcileFailures).toBe(1);
    expect((await row("outage-one"))?.reconcileAttemptedAt).not.toBeNull();

    resolved.now = () => Date.now() + 600_000;
    await reconcileCommerce(env.DB, resolved, env);
    expect((await row("outage-one"))?.reconcileFailures).toBe(0);
    expect((await row("outage-one"))?.lastReconciledAt).not.toBeNull();
  });

  it("reports repeated failures, backs off, and retries after a day", async () => {
    const account = uid("stall");
    let now = Date.now();
    await seed(account, "hopeless", now - 50_000, { reconcileFailures: RECONCILE_FAILURE_THRESHOLD - 1 });

    const resolved = commerce({ now: () => now });
    for (let pass = 0; pass < 4; pass++) await reconcileCommerce(env.DB, resolved, env);

    expect(provider.refreshes).toEqual(["hopeless"]);
    expect((await row("hopeless"))?.reconcileFailures).toBe(RECONCILE_FAILURE_THRESHOLD);
    const stalled = await stalledTransactions(env.DB);
    expect(stalled.map((entry) => entry.providerTransactionId)).toContain("hopeless");

    provider.transactions.set("hopeless", { state: "active" });
    now += 24 * 60 * 60 * 1000;
    await reconcileCommerce(env.DB, resolved, env);
    expect((await row("hopeless"))?.reconcileFailures).toBe(0);
  });

  it("clears failure diagnostics when the provider speaks again", async () => {
    const account = uid("revive");
    const id = await seed(account, "revived", Date.now() - 50_000, { reconcileFailures: 9, reconcileError: "The provider did not answer for this transaction" });
    const resolved = commerce();

    provider.transactions.set("revived", { state: "active" });
    await reconcileCommerce(env.DB, resolved, env);

    const after = await db.select().from(commerceTransactions).where(eq(commerceTransactions.id, id)).get();
    expect(after?.reconcileFailures).toBe(0);
    expect(after?.reconcileError).toBeNull();
  });
});

describe("acknowledgement", () => {
  it("acknowledges only after the grant is durable, and only once", async () => {
    const account = uid("ack");
    await seed(account, "needs-ack", Date.now() - 50_000, { acknowledgementState: "pending", sealedProviderState: "token-abc" });
    provider.transactions.set("needs-ack", { state: "active", requiresAcknowledgement: true, sealedProviderState: "token-abc" });

    const resolved = commerce();
    await reconcileCommerce(env.DB, resolved, env);

    expect(provider.acknowledged).toEqual(["needs-ack"]);
    expect((await row("needs-ack"))?.acknowledgementState).toBe("acknowledged");
    // The grant exists before the provider was told, never after.
    const grants = await db.select().from(entitlementGrants).where(eq(entitlementGrants.userId, account)).all();
    expect(grants).toHaveLength(1);

    // An acknowledged transaction is no longer swept for acknowledgement.
    await reconcileCommerce(env.DB, resolved, env);
    expect(provider.acknowledged).toEqual(["needs-ack"]);
  });

  it("leaves acknowledgement pending and retries it when the provider refuses", async () => {
    const account = uid("ack-retry");
    await seed(account, "ack-later", Date.now() - 50_000, { acknowledgementState: "pending", sealedProviderState: "token-xyz" });
    provider.transactions.set("ack-later", { state: "active", requiresAcknowledgement: true, sealedProviderState: "token-xyz" });
    provider.failAcknowledgement();

    const resolved = commerce();
    await reconcileCommerce(env.DB, resolved, env);
    // The ledger committed; only the provider's half failed, so the row stays
    // pending and counts a failure rather than being marked acknowledged.
    expect((await row("ack-later"))?.acknowledgementState).toBe("pending");
    expect((await row("ack-later"))?.reconcileFailures).toBe(1);

    provider.clearFailures();
    resolved.now = () => Date.now() + 600_000;
    await reconcileCommerce(env.DB, resolved, env);
    expect(provider.acknowledged).toEqual(["ack-later"]);
    expect((await row("ack-later"))?.acknowledgementState).toBe("acknowledged");
    expect((await row("ack-later"))?.reconcileFailures).toBe(0);
  });
});

describe("durable recovery", () => {
  it("retries a failed page, resumes its fixed window and deduplicates overlap", async () => {
    let now = Date.UTC(2026, 0, 1, 10, 0, 30);
    const windows: { until: number; cursor?: string }[] = [];
    const event = { providerEventId: "event", kind: "payment", reference: "id" };
    let attempts = 0;
    provider.recovery = {
      payments: async (_env, window) => {
        windows.push(window);
        if (windows.length === 1) throw new Error("outage");
        return { notifications: [event], next: window.cursor ? undefined : "second" };
      },
    };
    provider.resolveNotification = async () => {
      attempts++;
      if (attempts === 1) throw new Error("unavailable https://example.com/private-token");
      return null;
    };
    const tick = () => reconcileCommerce(env.DB, resolved, env);
    const resolved = commerce({ now: () => now });
    await tick();
    now += 3_600_000;
    await tick();
    now += 3_600_000;
    const status = await recoveryStatus(env.DB, now);
    expect(status.events.find((entry) => entry.provider === providerKey)?.error).toBe("Provider verification failed");
    expect(status.dueEvents).toContainEqual({ provider: providerKey, count: 1, oldestDueAt: expect.any(Number) });
    await tick();
    await tick();
    expect(windows).toHaveLength(3);
    expect(windows[2]).toMatchObject({ ...windows[1], cursor: "second" });
    expect(attempts).toBe(2);
    // The previous run started late. The next one starts on the hour.
    now = Date.UTC(2026, 0, 1, 13);
    await tick();
    expect(windows).toHaveLength(4);
    expect(attempts).toBe(2);
  });
  it("blocks a claim and its acknowledgement when a loss preceded the first purchase delivery", async () => {
    const account = uid("owner");
    const now = Date.now();
    await db.insert(users).values({ id: account, username: account, displayName: "player", isAnonymous: false, createdAt: now, updatedAt: now });
    provider.recovery = { voids: async () => ({ notifications: [{ providerEventId: "lost", reference: "id", kind: "void" }] }) };
    provider.resolveNotification = async () => ({ reversal: "early" });
    const resolved = resolveCommerce({ catalog: { free: {}, entitlements: [{ key: "pro" }], offers: [{ key: "pro", kind: "oneTime", name: "Pro", description: "", entitlements: ["pro"], providerReferences: { [providerKey]: "unlock" } }] }, providers: [provider] });
    await reconcileCommerce(env.DB, resolved, env);
    const claim = await recordVerifiedTransaction(env.DB, {
      accountId: account,
      provider: providerKey,
      catalog: resolved.catalog,
      now,
      transaction: { providerTransactionId: "early", providerReference: "unlock", state: "active", kind: "oneTime", purchasedAt: now, validFrom: now, requiresAcknowledgement: true, sealedProviderState: "sealed" },
    });
    expect(claim.acknowledgementPending).toBe(false);
    expect(await row("early")).toMatchObject({ state: "revoked", nextCheckAt: null });
    expect((await db.select().from(entitlementGrants).where(eq(entitlementGrants.userId, account)).get())?.revokedAt).toBe(now);
  });
  it("recovers a suspended subscription and sleeps until its next expiry", async () => {
    let now = Date.now();
    const resolved = commerce({ now: () => now });
    await seed(uid("hold"), "resuming", now);
    provider.transactions.set("resuming", { state: "suspended" });
    await reconcileCommerce(env.DB, resolved, env);
    now += 6 * 3600_000;
    provider.transactions.set("resuming", { state: "active", validUntil: now + 86400_000 });
    await reconcileCommerce(env.DB, resolved, env);
    expect(await row("resuming")).toMatchObject({ state: "active", nextCheckAt: now + 86400_000 });
  });
});
