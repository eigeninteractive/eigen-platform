import { and, asc, count, desc, eq, gte, isNotNull, lte, min, ne } from "drizzle-orm";
import { orm } from "../d1/orm.js";
import { commerceEvents, commerceRecovery, commerceTransactions } from "../d1/schema.js";
import { describe, enqueue, HOUR, processNotification, retryAt } from "./inbox.js";
import { nextHour, recordVerifiedTransaction } from "./ledger.js";
import { acknowledgeIfNeeded } from "./provider-lifecycle.js";
import type { CommerceProvider, ResolvedCommerce } from "./types.js";

export const RECONCILE_FAILURE_THRESHOLD = 10;

// Keep the window fixed across pages. The page and its continuation commit
// together. Overlap also covers clock skew and second-resolution list APIs.
async function recover(d1: D1Database, commerce: ResolvedCommerce, adapter: CommerceProvider, env: unknown) {
  const db = orm(d1);
  for (const [feed, read] of Object.entries(adapter.recovery ?? {})) {
    const now = commerce.now();
    const key = and(eq(commerceRecovery.provider, adapter.key), eq(commerceRecovery.feed, feed));
    let row = await db.select().from(commerceRecovery).where(key).get();
    if (!row) {
      row = await db
        .insert(commerceRecovery)
        .values({ provider: adapter.key, feed, since: Math.max(0, now - 24 * HOUR), nextAttemptAt: now })
        .onConflictDoNothing()
        .returning()
        .get();
    }
    if (!row || row.nextAttemptAt > now) continue;
    const lease = now + 300_000;
    const claimed = await db
      .update(commerceRecovery)
      .set({ nextAttemptAt: lease })
      .where(and(key, eq(commerceRecovery.nextAttemptAt, row.nextAttemptAt)))
      .returning({ feed: commerceRecovery.feed })
      .get();
    if (!claimed) continue;
    const owned = and(key, eq(commerceRecovery.nextAttemptAt, lease));
    const until = row.until ?? now;
    try {
      const page = await read(env, { from: Math.max(0, row.since - 300_000), until, ...(row.cursor ? { cursor: row.cursor } : {}) });
      const advance = page.next ? { cursor: page.next, until, nextAttemptAt: now } : { cursor: null, since: until, until: null, nextAttemptAt: nextHour(now) };
      await db.batch([
        db
          .update(commerceRecovery)
          .set({ ...advance, failures: 0 })
          .where(owned),
        ...page.notifications.map((n) => enqueue(d1, adapter.key, n, now)),
      ]);
    } catch (error) {
      console.error("commerce recovery", adapter.key, feed, describe(error));
      await db
        .update(commerceRecovery)
        .set({
          failures: row.failures + 1,
          nextAttemptAt: retryAt(now, row.failures, HOUR),
          // Re-read a fixed window from the start if a page token has expired.
          ...(row.cursor && row.failures >= 2 ? { cursor: null } : {}),
        })
        .where(owned);
    }
  }
}

async function refreshDue(d1: D1Database, commerce: ResolvedCommerce, adapter: CommerceProvider, env: unknown, urgent: boolean, limit: number) {
  if (!adapter.refresh) return;
  const db = orm(d1);
  const now = commerce.now();
  const t = commerceTransactions;
  const rows = await db
    .select()
    .from(t)
    .where(and(eq(t.provider, adapter.key), isNotNull(t.userId), lte(t.nextCheckAt, now), urgent ? eq(t.acknowledgementState, "pending") : ne(t.acknowledgementState, "pending")))
    .orderBy(asc(t.nextCheckAt))
    .limit(limit);
  for (const row of rows) {
    if (row.userId === null || row.nextCheckAt === null) continue;
    const observedAt = commerce.now();
    const claimed = await db
      .update(t)
      .set({ reconcileAttemptedAt: observedAt, nextCheckAt: observedAt + 300_000 })
      .where(and(eq(t.id, row.id), eq(t.revision, row.revision), eq(t.nextCheckAt, row.nextCheckAt)))
      .returning({ id: t.id })
      .get();
    if (!claimed) continue;
    try {
      const transaction = await adapter.refresh(env, { providerTransactionId: row.providerTransactionId, accountId: row.userId, providerReference: row.providerReference, kind: row.kind, acknowledgementPending: urgent, ...(row.sealedProviderState ? { sealedProviderState: row.sealedProviderState } : {}) });
      if (transaction.providerTransactionId !== row.providerTransactionId) throw new Error("Provider returned a different transaction");
      const reference = await recordVerifiedTransaction(d1, { catalog: commerce.catalog, provider: adapter.key, accountId: row.userId, transaction, observedAt, now: commerce.now(), reconciled: true });
      await acknowledgeIfNeeded(d1, adapter, env, reference, commerce.now);
      await db
        .update(t)
        .set({ reconcileFailures: 0, reconcileError: null })
        .where(and(eq(t.id, row.id), eq(t.observedAt, observedAt)));
    } catch (error) {
      const reason = describe(error);
      console.error("commerce refresh", adapter.key, row.id, reason);
      await db
        .update(t)
        .set({ reconcileFailures: row.reconcileFailures + 1, reconcileError: reason, nextCheckAt: retryAt(commerce.now(), row.reconcileFailures, urgent ? HOUR : 6 * HOUR) })
        .where(and(eq(t.id, row.id), eq(t.reconcileAttemptedAt, observedAt), lte(t.observedAt, observedAt), isNotNull(t.userId), isNotNull(t.nextCheckAt), urgent ? eq(t.acknowledgementState, "pending") : undefined));
    }
  }
}

/** Independent allowances keep acknowledgements, notification delivery and
 * ordinary subscription checks moving even when one queue is backed up. */
export async function reconcileCommerce(d1: D1Database, commerce: ResolvedCommerce, env: unknown) {
  // Budget for the Free Worker subrequest ceiling across all configured
  // stores. A refresh or notification can require several remote reads.
  const limit = Math.max(1, Math.floor(7 / commerce.providers.size));
  await Promise.all(
    [...commerce.providers.values()].map(async (adapter) => {
      await refreshDue(d1, commerce, adapter, env, true, limit);
      await recover(d1, commerce, adapter, env);
      const work = await orm(d1)
        .select()
        .from(commerceEvents)
        .where(and(eq(commerceEvents.provider, adapter.key), lte(commerceEvents.nextAttemptAt, commerce.now())))
        .orderBy(asc(commerceEvents.nextAttemptAt))
        .limit(limit);
      for (const row of work) await processNotification(d1, commerce, adapter, env, row);
      await refreshDue(d1, commerce, adapter, env, false, limit);
    }),
  );
}

/** Transactions in backoff, newest attempt first. */
export async function stalledTransactions(d1: D1Database, limit = 100): Promise<{ provider: string; providerTransactionId: string; offerKey: string; state: string; failures: number; error: string | null; attemptedAt: number | null; reconciledAt: number | null }[]> {
  return await orm(d1)
    .select({
      provider: commerceTransactions.provider,
      providerTransactionId: commerceTransactions.providerTransactionId,
      offerKey: commerceTransactions.offerKey,
      state: commerceTransactions.state,
      failures: commerceTransactions.reconcileFailures,
      error: commerceTransactions.reconcileError,
      attemptedAt: commerceTransactions.reconcileAttemptedAt,
      reconciledAt: commerceTransactions.lastReconciledAt,
    })
    .from(commerceTransactions)
    .where(gte(commerceTransactions.reconcileFailures, RECONCILE_FAILURE_THRESHOLD))
    .orderBy(desc(commerceTransactions.reconcileAttemptedAt))
    .limit(limit)
    .all();
}

/** Omit private notification references, cursors and sealed provider state. */
export async function recoveryStatus(d1: D1Database, now: number) {
  const db = orm(d1);
  const feeds = await db.select({ provider: commerceRecovery.provider, feed: commerceRecovery.feed, through: commerceRecovery.since, nextAttemptAt: commerceRecovery.nextAttemptAt, failures: commerceRecovery.failures }).from(commerceRecovery);
  const events = await db
    .select({ id: commerceEvents.id, provider: commerceEvents.provider, receivedAt: commerceEvents.receivedAt, failures: commerceEvents.failures, error: commerceEvents.error, nextAttemptAt: commerceEvents.nextAttemptAt })
    .from(commerceEvents)
    .where(isNotNull(commerceEvents.error))
    .orderBy(desc(commerceEvents.receivedAt))
    .limit(100);
  const dueEvents = await db
    .select({ provider: commerceEvents.provider, count: count(), oldestDueAt: min(commerceEvents.nextAttemptAt) })
    .from(commerceEvents)
    .where(lte(commerceEvents.nextAttemptAt, now))
    .groupBy(commerceEvents.provider);
  const dueTransactions = await db
    .select({ provider: commerceTransactions.provider, count: count(), oldestDueAt: min(commerceTransactions.nextCheckAt) })
    .from(commerceTransactions)
    .where(lte(commerceTransactions.nextCheckAt, now))
    .groupBy(commerceTransactions.provider);
  return { feeds, events, dueEvents, dueTransactions };
}
