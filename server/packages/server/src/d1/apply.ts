/**
 * The finish apply (step 3) and the fire-and-forget
 * summary upsert. Called from the DO post-commit, never under the
 * input gate.
 *
 * Rating deltas are computed HERE, not in the DO: they depend on global
 * cross-game priors, and any prior snapshotted into the DO is stale by
 * construction (games can run for days). The whole apply (summary row,
 * rating CAS, history log, and the `finish_id` marker) is ONE `batch()`
 * transaction, so the dedupe marker and the effects it guards can never
 * disagree.
 *
 * The CAS: each history INSERT is stamped with the `player_ratings.revision`
 * its delta was computed against, and `idx_rating_history_{user,bot}_cas`
 * makes (identity, pool, revision_before) unique. A concurrent finish that
 * read the same revision therefore collides on that index, its batch rolls
 * back, and we re-read fresh priors and recompute. Within one committed
 * batch there is no concurrent writer, so a history row that landed
 * guarantees its paired rating write did too.
 *
 * Ordering: every write here after the create names the Durable Object `seq`
 * of the commit it mirrors and lands only when the row is not already newer
 * (see `games` in the schema). A batch statement that matches nothing does not
 * fail the batch, so each statement that follows the guarded update restates
 * the guard rather than relying on the update having happened.
 */

import { computeRatings, defaultRating, displayRating, GameBugError, type GameStatus, type RatingDelta, type Seat } from "@eigeninteractive/kernel";
import type { GameAccess, JsonObject, OutcomeEntry } from "@eigeninteractive/rules";
import { and, count, eq, exists, inArray, isNull, lt, lte, max, or, sql } from "drizzle-orm";
import type { BatchItem } from "drizzle-orm/batch";
import type { SelectedContent } from "../commerce/types.js";
import type { GameOrigin } from "../protocol.js";
import { isCommercialLimitReached, isUniqueViolation } from "./errors.js";
import { orm } from "./orm.js";
import { ratingDeltaFromRow } from "./reads.js";
import { commerceCapacity, commerceUsage, creationOperations, gameContent, gameFinishes, games, participants, playerRatings, ratingHistory, users } from "./schema.js";

export interface FinishApplyInput {
  gameId: string;
  /** The DO-minted idempotency key. The apply is a no-op replay when
   * the games row already carries it. */
  finishId: string;
  outcomes: OutcomeEntry[];
  roster: Seat[];
  rated: boolean;
  ratingPool: string | null;
  /** The finishing commit's `seq`. */
  seq: number;
  now: number;
}

const CAS_ATTEMPTS = 5;

/** The roster still names this revision: true after a guarded update that landed,
 * or when an equal-revision write already had. What the statements after that
 * update in one batch condition on. */
function rosterAt(db: ReturnType<typeof orm>, gameId: string, seq: number) {
  return exists(
    db
      .select({ id: games.id })
      .from(games)
      .where(and(eq(games.id, gameId), eq(games.rosterSeq, seq))),
  );
}

/** The row is not newer than this revision, so a write carrying it may land. */
function notNewerThan(seq: number) {
  return lte(games.seq, seq);
}

/** Apply one finished game to D1. Returns the rated deltas (null for an
 * unrated game) for the DO to deliver as the ratings transition. Throws on
 * failure, so the caller logs and keeps the outbox row (single attempt at
 * the call site; the internal loop only absorbs CAS conflicts). */
export async function applyFinish(d1: D1Database, input: FinishApplyInput): Promise<RatingDelta[] | null> {
  const db = orm(d1);
  /** Non-null exactly when this finish is rated: the sole rated/pool gate. */
  const pool = input.rated ? input.ratingPool : null;

  for (let attempt = 1; attempt <= CAS_ATTEMPTS; attempt++) {
    const game = await db.select({ finishId: games.finishId }).from(games).where(eq(games.id, input.gameId)).get();
    if (!game) throw new GameBugError(`No games row for ${input.gameId} at finish apply`);
    if (game.finishId === input.finishId) return pool !== null ? await recoverDeltas(d1, input.finishId) : null;
    if (game.finishId !== null) {
      throw new GameBugError(`Game ${input.gameId} already finished under ${game.finishId}`);
    }

    const summaryUpdate = db
      .update(games)
      .set({
        status: "finished",
        outcomes: input.outcomes,
        finishId: input.finishId,
        finishedAt: input.now,
        pendingPlayers: [],
        turnDeadline: null,
        seq: input.seq,
        updatedAt: input.now,
      })
      .where(and(eq(games.id, input.gameId), isNull(games.finishId), notNewerThan(input.seq)));
    // The history sync cursor, appended in the same batch and under the same
    // guard as the summary above, so the number the database assigns reflects
    // the order finishes COMMIT in. It runs FIRST: its guard reads the
    // pre-update row. Nothing absorbs a conflict here, because the guard makes
    // one unreachable -- a second row for one game would need the row to still
    // be unfinished -- and `game_id`'s unique index is where that invariant is
    // stated. A finish sequenced twice is a bug, and should say so.
    const finishSequence = db.insert(gameFinishes).select(
      db
        // The rowid is spelled out because Drizzle's insert-select wants a
        // value for every column of the target; NULL is how SQLite is asked
        // to assign the next one.
        .select({ seq: sql<number>`NULL`.as("seq"), gameId: games.id })
        .from(games)
        .where(and(eq(games.id, input.gameId), isNull(games.finishId), notNewerThan(input.seq))),
    );
    const finalSeats = rosterStatements(db, { gameId: input.gameId, seats: input.roster, seq: input.seq, now: input.now });
    const capacityRelease = db.delete(commerceCapacity).where(eq(commerceCapacity.gameId, input.gameId));

    if (pool === null) {
      await db.batch([finishSequence, summaryUpdate, ...finalSeats, capacityRelease]);
      return null;
    }

    const priors = await readPriors(d1, pool, input.roster);
    const players = input.outcomes.map((entry) => {
      const seat = input.roster.find((s) => s.playerIndex === entry.playerIndex);
      if (!seat) throw new GameBugError(`Outcome for unknown seat ${entry.playerIndex}`);
      const prior = priors.get(identityKey(seat.userId, seat.botId)) ?? { ...defaultRating(), revision: 0 };
      return {
        playerIndex: entry.playerIndex,
        userId: seat.userId,
        botId: seat.botId,
        mu: prior.mu,
        sigma: prior.sigma,
        placement: entry.placement,
        teamIndex: entry.teamIndex,
      };
    });

    const results = computeRatings(players);
    const allDeltas: RatingDelta[] = results.map((r) => {
      const key = identityKey(r.identity.userId, r.identity.botId);
      const prior = priors.get(key) ?? { ...defaultRating(), revision: 0 };
      return {
        identity: r.identity,
        pool,
        muBefore: prior.mu,
        sigmaBefore: prior.sigma,
        displayBefore: displayRating(prior.mu, prior.sigma),
        muAfter: r.mu,
        sigmaAfter: r.sigma,
        displayAfter: displayRating(r.mu, r.sigma),
        displayChange: displayRating(r.mu, r.sigma) - displayRating(prior.mu, prior.sigma),
      };
    });

    // Purge guard: a seat whose account was deleted since this game
    // began still carries its userId in the DO roster (the purge nulls only
    // the D1 mirror, never wakes the DO), so it survives into `players` and
    // shapes the OpenSkill field, but it must NOT get a rating row, or the
    // purge would resurrect a player_ratings entry for a non-existent user.
    // Skip the write (and the returned delta) for any user identity no longer
    // in `users`; bots are never purged. Mirrors the old
    // `apply_rating_updates` existence guard. Recovery agrees by construction:
    // `recoverDeltas` reads history rows, which likewise lack the skipped seat.
    const deltaUserIds = allDeltas.flatMap((d) => (d.identity.userId !== null ? [d.identity.userId] : []));
    const existingUsers = await readExistingUsers(d1, deltaUserIds);
    const deltas = allDeltas.filter((d) => d.identity.userId === null || existingUsers.has(d.identity.userId));

    const statements = [finishSequence, summaryUpdate, ...finalSeats, capacityRelease, ...ratingStatements(db, input, pool, deltas, priors)];
    try {
      await db.batch(statements as [typeof finishSequence, ...typeof statements]);
      return deltas;
    } catch (error) {
      // Only a CAS conflict is retryable, and it is the ONLY error this batch
      // is expected to produce: a concurrent finish collided on
      // idx_rating_history_*_cas. Anything else (a schema mistake, a D1
      // outage) is deterministic or needs a different remedy, and retrying it
      // four more times just delays the report, so it propagates now.
      if (!isUniqueViolation(error) || attempt === CAS_ATTEMPTS) throw error;
    }
  }
  throw new GameBugError("unreachable: CAS loop exit");
}

interface PriorRow {
  mu: number;
  sigma: number;
  /** The row's CAS counter. Absent from the map ⇒ no player_ratings row yet,
   * which the apply reads as revision 0. */
  revision: number;
}

function identityKey(userId: string | null, botId: string | null): string {
  return userId !== null ? `u:${userId}` : `b:${botId}`;
}

/** Which of these user ids still exist: the purge guard's read (see the
 * call site). Empty in ⇒ empty out, no round trip. */
async function readExistingUsers(d1: D1Database, userIds: string[]): Promise<Set<string>> {
  if (userIds.length === 0) return new Set();
  const rows = await orm(d1).select({ id: users.id }).from(users).where(inArray(users.id, userIds)).all();
  return new Set(rows.map((r) => r.id));
}

/** One round trip for the whole roster (this runs inside the CAS loop):
 * every identified seat's rating row in the pool, keyed for the recompute. */
async function readPriors(d1: D1Database, pool: string, roster: Seat[]): Promise<Map<string, PriorRow>> {
  const priors = new Map<string, PriorRow>();
  const userIds = roster.flatMap((s) => (s.userId !== null ? [s.userId] : []));
  const botIds = roster.flatMap((s) => (s.userId === null && s.botId !== null ? [s.botId] : []));
  const identities = [...(userIds.length > 0 ? [inArray(playerRatings.userId, userIds)] : []), ...(botIds.length > 0 ? [inArray(playerRatings.botId, botIds)] : [])];
  if (identities.length === 0) return priors; // every seat purged: defaults
  const rows = await orm(d1)
    .select({ userId: playerRatings.userId, botId: playerRatings.botId, mu: playerRatings.mu, sigma: playerRatings.sigma, revision: playerRatings.revision })
    .from(playerRatings)
    .where(and(eq(playerRatings.pool, pool), or(...identities)))
    .all();
  for (const row of rows) {
    priors.set(identityKey(row.userId, row.botId), { mu: row.mu, sigma: row.sigma, revision: row.revision });
  }
  return priors;
}

/** Per identity: the history INSERT, stamped with the revision this delta
 * was computed against, which is the CAS (see the module docstring), then
 * the paired rating write. A never-rated identity has `revision_before = 0`
 * and gets an INSERT; everyone else gets an UPDATE to `revision_before + 1`.
 *
 * Both paths are guarded by the same index, so a first-time identity racing
 * another first-time write and an established identity racing a concurrent
 * finish fail identically and take the same retry. */
function ratingStatements(db: ReturnType<typeof orm>, input: FinishApplyInput, pool: string, deltas: RatingDelta[], priors: Map<string, PriorRow>) {
  const statements = [];
  for (const delta of deltas) {
    const { userId, botId } = delta.identity;
    const revisionBefore = priors.get(identityKey(userId, botId))?.revision ?? 0;

    statements.push(
      db.insert(ratingHistory).values({
        id: crypto.randomUUID(),
        userId,
        botId,
        gameId: input.gameId,
        pool,
        finishId: input.finishId,
        revisionBefore,
        muBefore: delta.muBefore,
        sigmaBefore: delta.sigmaBefore,
        displayBefore: delta.displayBefore,
        muAfter: delta.muAfter,
        sigmaAfter: delta.sigmaAfter,
        displayAfter: delta.displayAfter,
        displayChange: delta.displayChange,
        createdAt: input.now,
      }),
    );

    if (revisionBefore === 0) {
      statements.push(
        db.insert(playerRatings).values({
          id: crypto.randomUUID(),
          userId,
          botId,
          pool,
          mu: delta.muAfter,
          sigma: delta.sigmaAfter,
          displayRating: delta.displayAfter,
          revision: 1,
          createdAt: input.now,
          updatedAt: input.now,
        }),
      );
    } else {
      const identityWhere = userId !== null ? and(eq(playerRatings.userId, userId), eq(playerRatings.pool, pool)) : and(eq(playerRatings.botId, botId as string), eq(playerRatings.pool, pool));
      statements.push(
        db
          .update(playerRatings)
          .set({
            mu: delta.muAfter,
            sigma: delta.sigmaAfter,
            displayRating: delta.displayAfter,
            revision: revisionBefore + 1,
            updatedAt: input.now,
          })
          // Redundant given the history index above; a silent no-op here
          // is unreachable once that INSERT committed. Kept as a cheap
          // assertion, not as the guard.
          .where(and(identityWhere, eq(playerRatings.revision, revisionBefore))),
      );
    }
  }
  return statements;
}

/** A crashed-then-re-poked apply already landed: rebuild the deltas the DO
 * still needs (for the ratings transition) from the history rows. */
async function recoverDeltas(d1: D1Database, finishId: string): Promise<RatingDelta[]> {
  const db = orm(d1);
  const rows = await db.select().from(ratingHistory).where(eq(ratingHistory.finishId, finishId)).all();
  return rows.map(ratingDeltaFromRow);
}

/** The display upsert after a non-finishing transition: fire-and-forget
 * post-commit (the DO leaves it unawaited, under a retry), re-derivable from
 * the DO at any time. */
export async function updateSummary(d1: D1Database, args: { gameId: string; pendingPlayers: number[]; turnDeadline: number | null; seq: number; now: number }): Promise<void> {
  const db = orm(d1);
  await db
    .update(games)
    .set({
      status: "active",
      pendingPlayers: args.pendingPlayers,
      turnDeadline: args.turnDeadline,
      seq: args.seq,
      updatedAt: sql`case when ${games.seq} < ${args.seq} then ${args.now} else ${games.updatedAt} end`,
    })
    .where(and(eq(games.id, args.gameId), notNewerThan(args.seq)));
}

/** The roster mirror after a committed waiting-room command. The DO's
 * roster is the integrity copy; this rewrites the D1 display copy wholesale
 * (delete + reinsert), which is idempotent and immune to per-row drift.
 * Fire-and-forget post-commit (the DO leaves it unawaited, under a retry).
 *
 * Each reinsert is an `INSERT ... SELECT` from the game's own row at this
 * revision, so it carries the same guard as the delete: a stale mirror must
 * leave the roster a newer one wrote, not delete it and put back an older one. */
export async function mirrorRoster(d1: D1Database, args: { gameId: string; status: GameStatus; seats: Seat[]; seq: number; now: number }): Promise<void> {
  const db = orm(d1);
  const header = db
    .update(games)
    .set({
      status: args.status,
      seq: args.seq,
      updatedAt: sql`case when ${games.seq} < ${args.seq} then ${args.now} else ${games.updatedAt} end`,
    })
    .where(and(eq(games.id, args.gameId), notNewerThan(args.seq)));
  const statements = rosterStatements(db, args);
  if (args.status === "aborted") {
    statements.push(db.delete(commerceCapacity).where(and(eq(commerceCapacity.gameId, args.gameId), rosterAt(db, args.gameId, args.seq))));
  }
  await db.batch([header, ...statements]);
}

// Summary writes can overtake lobby writes. Only a newer roster can supersede
// these seats. Finish includes the roster in the same transaction as history.
function rosterStatements(db: ReturnType<typeof orm>, args: { gameId: string; seq: number; now: number; seats: Seat[] }): BatchItem<"sqlite">[] {
  const statements: BatchItem<"sqlite">[] = [
    db
      .update(games)
      .set({ rosterSeq: args.seq })
      .where(and(eq(games.id, args.gameId), lte(games.rosterSeq, args.seq))),
    db.delete(participants).where(and(eq(participants.gameId, args.gameId), rosterAt(db, args.gameId, args.seq))),
  ];
  for (const seat of args.seats) {
    statements.push(
      db.insert(participants).select(
        db
          .select({
            id: sql<string>`${crypto.randomUUID()}`.as("id"),
            gameId: games.id,
            userId: sql<string | null>`(select id from users where id = ${seat.userId})`.as("user_id"),
            botId: sql<string | null>`${seat.botId}`.as("bot_id"),
            playerIndex: sql<number>`${seat.playerIndex}`.as("player_index"),
            type: sql<Seat["type"]>`${seat.type}`.as("type"),
            createdAt: sql<number>`${args.now}`.as("created_at"),
          })
          .from(games)
          .where(and(eq(games.id, args.gameId), eq(games.rosterSeq, args.seq))),
      ),
    );
  }
  return statements;
}

/** The worker-direct create, engine-owned so implementors never touch
 * the D1 schema: seats already validated by worker policy. */
export interface CreateGameInput {
  gameId: string;
  createdBy: string | null;
  status: Extract<GameStatus, "waiting" | "ready">;
  access: GameAccess;
  origin: GameOrigin;
  schemaVersion: number;
  config: JsonObject;
  turnSeconds: number | null;
  budgetSeconds: number | null;
  incrementSeconds: number | null;
  rated: boolean;
  ratingPool: string | null;
  minPlayers: number;
  maxPlayers: number;
  shortCode: string;
  seats: Seat[];
  /** When the game began. `now` for an online create, which begins here; a
   * local game began on the device, possibly days earlier, so it carries its
   * own instant (clamped to `now` by the route, since it is a client claim) and
   * history sorts by when it was played rather than when it synchronized. */
  createdAt: number;
  now: number;
  /** Present on client-facing creates; omitted only by low-level test/repair
   * utilities that seed a game directly. */
  creation?: {
    creatorId: string;
    creationId: string;
    fingerprint: string;
  };
  content?: readonly SelectedContent[];
  usage?: readonly {
    metric: "game.create.success" | "bot.game.success";
    periodKey: string;
    /** Null records usage without a commercial maximum. */
    maximum: number | null;
    operationId: string;
  }[];
  capacity?: {
    maximum: number;
  };
}

export class CommercialLimitWriteError extends Error {}

/** Write the games row + one participants row per seat, atomically. The DO
 * lazy-inits from exactly these rows on first contact.
 *
 * A duplicate short code is the only expected insert collision; callers retry
 * it with a newly generated code. */
export async function createGame(d1: D1Database, input: CreateGameInput): Promise<void> {
  const db = orm(d1);
  const statements: BatchItem<"sqlite">[] = [
    db.insert(games).values({
      id: input.gameId,
      createdBy: input.createdBy,
      status: input.status,
      access: input.access,
      origin: input.origin,
      schemaVersion: input.schemaVersion,
      config: input.config,
      turnSeconds: input.turnSeconds,
      budgetSeconds: input.budgetSeconds,
      incrementSeconds: input.incrementSeconds,
      rated: input.rated,
      ratingPool: input.ratingPool,
      minPlayers: input.minPlayers,
      maxPlayers: input.maxPlayers,
      shortCode: input.shortCode,
      createdAt: input.createdAt,
      updatedAt: input.now,
    }),
    db.insert(participants).values(input.seats.map((s) => ({ id: crypto.randomUUID(), gameId: input.gameId, userId: s.userId, botId: s.botId, playerIndex: s.playerIndex, type: s.type, createdAt: input.now }))),
  ];
  if (input.creation !== undefined) {
    statements.push(
      db.insert(creationOperations).values({
        id: crypto.randomUUID(),
        creatorId: input.creation.creatorId,
        creationId: input.creation.creationId,
        fingerprint: input.creation.fingerprint,
        gameId: input.gameId,
        shortCode: input.shortCode,
        createdAt: input.now,
      }),
    );
  }
  if (input.content !== undefined && input.content.length > 0) {
    statements.push(
      db.insert(gameContent).values(
        input.content.map((item) => ({
          id: crypto.randomUUID(),
          gameId: input.gameId,
          collection: item.collection,
          itemId: item.id,
          classification: item.classification,
          ownership: item.ownership,
        })),
      ),
    );
  }
  for (const usage of input.usage ?? []) {
    const slot = sql<number>`coalesce(${max(commerceUsage.slot)} + 1, 1)`;
    const nextSlot = db
      .select({ slot: usage.maximum === null ? slot : sql<number>`case when ${lt(count(), usage.maximum)} then ${slot} else null end` })
      .from(commerceUsage)
      .where(and(eq(commerceUsage.userId, input.createdBy as string), eq(commerceUsage.metric, usage.metric), eq(commerceUsage.periodKey, usage.periodKey)));
    statements.push(
      db.insert(commerceUsage).values({
        id: crypto.randomUUID(),
        userId: input.createdBy as string,
        metric: usage.metric,
        periodKey: usage.periodKey,
        slot: sql`(${nextSlot})`,
        operationId: usage.operationId,
        createdAt: input.now,
      }),
    );
  }
  if (input.capacity !== undefined) {
    const nextSlot = db
      .select({ slot: sql<number>`case when ${lt(count(), input.capacity.maximum)} then coalesce(${max(commerceCapacity.slot)} + 1, 1) else null end` })
      .from(commerceCapacity)
      .where(and(eq(commerceCapacity.userId, input.createdBy as string), eq(commerceCapacity.metric, "games.openCreated")));
    statements.push(
      db.insert(commerceCapacity).values({
        id: crypto.randomUUID(),
        userId: input.createdBy as string,
        metric: "games.openCreated",
        slot: sql`(${nextSlot})`,
        gameId: input.gameId,
        createdAt: input.now,
      }),
    );
  }
  try {
    await db.batch(statements as [BatchItem<"sqlite">, ...BatchItem<"sqlite">[]]);
  } catch (error) {
    // Only the guarded insert's own verdict. A slot COLLISION means another
    // write of this account's took the number first, which says nothing about
    // whether the allowance is spent, so it stays a retryable D1 error.
    if (isCommercialLimitReached(error)) throw new CommercialLimitWriteError("Commercial limit reached");
    throw error;
  }
}

export async function readCreationOperation(d1: D1Database, creatorId: string, creationId: string) {
  return await orm(d1)
    .select()
    .from(creationOperations)
    .where(and(eq(creationOperations.creatorId, creatorId), eq(creationOperations.creationId, creationId)))
    .get();
}

/** Lazy-init read: the D1 game + participants rows the DO copies into
 * its `meta`/`roster` on first contact, in one batched round trip. */
export async function readGameRow(d1: D1Database, gameId: string) {
  const db = orm(d1);
  const [gameRows, seatRows] = await db.batch([
    db.select().from(games).where(eq(games.id, gameId)),
    db.select({ playerIndex: participants.playerIndex, userId: participants.userId, botId: participants.botId, type: participants.type }).from(participants).where(eq(participants.gameId, gameId)).orderBy(participants.playerIndex),
  ]);
  const game = gameRows[0];
  if (game === undefined) return undefined;
  const roster: Seat[] = seatRows;
  return { ...game, participants: roster };
}
