import { and, eq, inArray, isNull, sql } from "drizzle-orm";
import { orm } from "../d1/orm.js";
import { commerceEvents, commerceTransactions, entitlementGrants } from "../d1/schema.js";
import { HttpError } from "../http.js";
import { recordVerifiedEvent } from "./ledger.js";
import { ProviderRefusal, ProviderRequestError } from "./provider-kit.js";
import { acknowledgeIfNeeded } from "./provider-lifecycle.js";
import type { CommerceNotification, CommerceProvider, ResolvedCommerce } from "./types.js";

export const HOUR = 3_600_000;

export function retryAt(now: number, failures: number, cap = 6 * HOUR) {
  return now + Math.round(Math.min(cap, 300_000 * 2 ** Math.min(failures, 8) * (1 + Math.random() * 0.2)));
}

// Never persist a provider response body or a token-bearing request URL.
export function describe(error: unknown) {
  if (error instanceof ProviderRequestError) return `${error.provider} responded ${error.status}`;
  return error instanceof HttpError || error instanceof ProviderRefusal ? error.message.slice(0, 300) : "Provider verification failed";
}

export function enqueue(d1: D1Database, provider: string, notification: CommerceNotification, now: number, nextAttemptAt = now) {
  return orm(d1).insert(commerceEvents).values({ id: crypto.randomUUID(), provider, providerEventId: notification.providerEventId, notification, receivedAt: now, nextAttemptAt }).onConflictDoNothing();
}

type Work = typeof commerceEvents.$inferSelect;

export async function processNotification(d1: D1Database, commerce: ResolvedCommerce, adapter: CommerceProvider, env: unknown, work: Work) {
  const db = orm(d1);
  const started = commerce.now();
  const open = and(eq(commerceEvents.id, work.id), isNull(commerceEvents.processedAt));
  if (work.nextAttemptAt === null || !work.notification || !adapter.resolveNotification) return;
  // Claim just this delivery. An interrupted waitUntil becomes eligible again.
  const lease = started + 300_000;
  const claimed = await db
    .update(commerceEvents)
    .set({ nextAttemptAt: lease })
    .where(and(open, eq(commerceEvents.nextAttemptAt, work.nextAttemptAt)))
    .returning({ id: commerceEvents.id })
    .get();
  if (!claimed) return;
  const owned = and(open, eq(commerceEvents.nextAttemptAt, lease));
  try {
    const event = await adapter.resolveNotification(env, work.notification);
    const now = commerce.now();
    if (event === "pending") {
      const delay = Math.max(300_000, Math.min(6 * HOUR, now - work.receivedAt));
      await db
        .update(commerceEvents)
        .set({ nextAttemptAt: now + delay, failures: 0, error: null })
        .where(owned);
      return;
    }
    const done = { notification: null, processedAt: now, nextAttemptAt: null, error: null, failures: 0 };
    if (event && "reversal" in event) {
      // Play's feed includes past subscription orders as well as unlocks.
      // Only the current subscription can say whether it still serves.
      const target = and(eq(commerceTransactions.provider, adapter.key), eq(commerceTransactions.providerTransactionId, event.reversal));
      const unlock = and(target, eq(commerceTransactions.kind, "oneTime"));
      await db.batch([
        db
          .update(commerceEvents)
          .set({ ...done, reversal: event.reversal })
          .where(owned),
        db.update(commerceTransactions).set({ state: "revoked", nextCheckAt: null, acknowledgementState: "notRequired", revision: crypto.randomUUID(), updatedAt: now }).where(unlock),
        db
          .update(entitlementGrants)
          .set({ revokedAt: now, updatedAt: now })
          .where(inArray(entitlementGrants.sourceTransactionId, db.select({ id: commerceTransactions.id }).from(commerceTransactions).where(unlock))),
        db
          .update(commerceTransactions)
          .set({ nextCheckAt: now })
          .where(and(target, eq(commerceTransactions.kind, "subscription"), sql`${commerceTransactions.userId} is not null`)),
      ]);
      return;
    }
    const reference = event && (await recordVerifiedEvent(d1, { catalog: commerce.catalog, provider: adapter.key, event, now, observedAt: started }));
    await db.update(commerceEvents).set(done).where(owned);
    // Acknowledgement is independently durable on the transaction.
    if (reference) await acknowledgeIfNeeded(d1, adapter, env, reference, commerce.now).catch((error) => console.error("commerce acknowledgement pending", adapter.key, describe(error)));
  } catch (error) {
    const reason = describe(error);
    console.error("commerce notification", adapter.key, work.id, reason);
    const refused = error instanceof ProviderRefusal;
    await db
      .update(commerceEvents)
      .set({ nextAttemptAt: refused ? null : retryAt(commerce.now(), work.failures), error: reason, failures: work.failures + 1, ...(refused ? { notification: null, processedAt: commerce.now() } : {}) })
      .where(owned);
  }
}
