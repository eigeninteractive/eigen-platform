/**
 * Account deletion & guest purge: the one path shared
 * by the `DELETE /api/engine/me` route and the cron guest sweep.
 *
 * After live game cleanup, one D1 batch revokes sessions, removes the
 * auth user and purges player data. Seats and
 * createdBy are anonymized (SET NULL) to keep
 * finished-game history readable as "Deleted User"; ratings, history,
 * relationships, and device rows are deleted; the `users` row goes last.
 */

import { and, eq, inArray, or } from "drizzle-orm";
import { authUser, identities } from "../d1/auth-schema.js";
import { orm } from "../d1/orm.js";
import { commerceCapacity, commerceCheckoutOperations, commerceProviderAccounts, commerceTransactions, commerceUsage, creationOperations, deviceInstallations, entitlementGrants, games, participants, playerRatings, ratingHistory, relationships, users } from "../d1/schema.js";
import type { GameStub, SingleCommand } from "../protocol.js";

/** The engine surface the lifecycle paths need, supplied by `createEngine`
 * (route handlers and the `scheduled` handler alike). */
export interface EngineOps {
  d1: D1Database;
  stub(gameId: string): GameStub;

  /** The avatars R2 bucket, or null when uploads aren't enabled. The user's
   * avatar object (key = uid) is deleted on purge when present. */
  avatarBucket: R2Bucket | null;
}

/** One of the user's still-live games and how the purge must clear their seat. */
interface LiveSeat {
  gameId: string;
  status: "waiting" | "ready" | "active";
  isCreator: boolean;
  seat: number;
}

/** The user's live games (waiting/ready/active) with their seat, through the
 * participants index. No limit: a deletion must clear every one. */
async function readLiveSeats(d1: D1Database, userId: string): Promise<LiveSeat[]> {
  const rows = await orm(d1)
    .select({ gameId: games.id, status: games.status, createdBy: games.createdBy, seat: participants.playerIndex })
    .from(participants)
    .innerJoin(games, eq(participants.gameId, games.id))
    .where(and(eq(participants.userId, userId), inArray(games.status, ["waiting", "ready", "active"])))
    .all();
  return rows.map((r) => ({ gameId: r.gameId, status: r.status as LiveSeat["status"], isCreator: r.createdBy === userId, seat: r.seat }));
}

/** Clear the user from one live game: forfeit an active game, cancel a lobby
 * they created, else leave it. Single attempt: a failure logs and the
 * rest of the purge continues (an orphaned seat is caught by the cron reap /
 * timeout, never blocking the account deletion). */
async function clearSeat(ops: EngineOps, userId: string, seat: LiveSeat): Promise<void> {
  const base = { gameId: seat.gameId, actor: { userId, botId: null } };
  const cmd: SingleCommand = seat.status === "active" ? { kind: "lifecycle", type: "forfeit", seat: seat.seat, ...base } : seat.isCreator ? { kind: "cancel", ...base } : { kind: "leave", ...base };
  try {
    const result = await ops.stub(seat.gameId).handle(cmd);
    if (!result.ok) console.warn(`purge: clearing ${userId} from game ${seat.gameId} (${cmd.kind}) refused: ${result.code} ${result.message}`);
  } catch (error) {
    console.error(`purge: clearing ${userId} from game ${seat.gameId} (${cmd.kind}) failed`, error);
  }
}

/** The preserve-vs-delete, as one D1 transaction. Anonymize the seats and
 * createdBy (history stays readable); delete the personal rows; the `users`
 * row last. */
async function purgeD1(d1: D1Database, userId: string): Promise<void> {
  const db = orm(d1);
  await db.batch([
    db.delete(authUser).where(inArray(authUser.id, db.select({ id: identities.userId }).from(identities).where(eq(identities.playerId, userId)))),
    db.update(participants).set({ userId: null }).where(eq(participants.userId, userId)),
    db.update(games).set({ createdBy: null }).where(eq(games.createdBy, userId)),
    db.delete(relationships).where(or(eq(relationships.userId1, userId), eq(relationships.userId2, userId))),
    db.delete(playerRatings).where(eq(playerRatings.userId, userId)),
    db.delete(ratingHistory).where(eq(ratingHistory.userId, userId)),
    db.delete(deviceInstallations).where(eq(deviceInstallations.userId, userId)),
    db.delete(commerceCapacity).where(eq(commerceCapacity.userId, userId)),
    db.delete(commerceUsage).where(eq(commerceUsage.userId, userId)),
    db.delete(commerceCheckoutOperations).where(eq(commerceCheckoutOperations.userId, userId)),
    db.delete(commerceProviderAccounts).where(eq(commerceProviderAccounts.userId, userId)),
    db.delete(creationOperations).where(eq(creationOperations.creatorId, userId)),
    db.delete(entitlementGrants).where(eq(entitlementGrants.userId, userId)),
    db.update(commerceTransactions).set({ userId: null, sealedProviderState: null, nextCheckAt: null, acknowledgementState: "notRequired", updatedAt: Date.now() }).where(eq(commerceTransactions.userId, userId)),
    db.delete(users).where(eq(users.id, userId)),
  ]);
}

/** Claim before game cleanup so a stale guest sweep cannot delete an
 * account that has just upgraded. The atomic purge also revokes sessions. */
export async function purgeUser(ops: EngineOps, userId: string, guestOnly = false): Promise<void> {
  const db = orm(ops.d1);
  const claimed = await db
    .update(identities)
    .set({ deleting: true })
    .where(and(eq(identities.playerId, userId), guestOnly ? inArray(identities.userId, db.select({ id: authUser.id }).from(authUser).where(eq(authUser.isAnonymous, true))) : undefined))
    .returning();
  if (guestOnly && !claimed.length && (await db.select().from(identities).where(eq(identities.playerId, userId)).get())) return;
  try {
    const seats = await readLiveSeats(ops.d1, userId);
    for (const seat of seats) await clearSeat(ops, userId, seat);
    await purgeD1(ops.d1, userId);
  } catch (error) {
    await db.update(identities).set({ deleting: false }).where(eq(identities.playerId, userId));
    throw error;
  }
  // Best-effort: the avatar object outlives the D1 row otherwise. A
  // failure just leaves an orphaned blob: harmless, no identity points at it.
  if (ops.avatarBucket !== null) {
    await ops.avatarBucket.delete(userId).catch((error) => console.error(`purge: deleting avatar for ${userId} failed`, error));
  }
}
