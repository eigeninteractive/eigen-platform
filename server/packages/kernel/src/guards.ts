/**
 * Source-level invariant guards over hook envelopes (ports of the EF-era
 * `assert*` helpers, catching a game bug at the transition that creates it, not
 * on the next read), plus the same-view rule: the kernel's simultaneous-move
 * acceptance policy.
 */

import type { Envelope, GameModule, GameSchemas, Json, JsonObject } from "@eigeninteractive/rules";
import { GameBugError } from "./errors.js";
import { parseStoredPayload } from "./schema.js";

/** Validate the state a hook returned against the game's version schema
 * before it is committed, catching a hook that wrote a malformed or
 * wrong-version shape at the source instead of on the next read.
 * Validate-only: the original envelope object is what gets persisted. */
export function assertHookState(schemas: GameSchemas, envelope: Envelope, schemaVersion: number): void {
  parseStoredPayload(schemas.state, envelope.state, "hook-returned state", schemaVersion);
}

/** Enforce that a forfeit actually removes the forfeited seat: a hook that
 * leaves `targetSeat` in the pending set is a game bug. Left uncaught, the
 * account-deletion purge would turn that seat into a ghost: no identity, yet
 * still holding a deadline the timeout alarm fires at forever. */
export function assertForfeitPending(targetSeat: number, envelope: Envelope, schemaVersion: number): void {
  if (envelope.next?.required.includes(targetSeat) || envelope.next?.optional?.includes(targetSeat)) {
    throw new GameBugError(`Forfeit hook left the forfeited seat ${targetSeat} in the pending set (schemaVersion ${schemaVersion}); a forfeit must remove its target seat from pending`);
  }
}

/** Enforce that every pending seat has someone behind it: a seat whose
 * account was purged mid-game (both ids null) can never act, so a hook that
 * returns it as pending is a game bug, typically rules deriving pending from
 * the participant count instead of from who is still in the game. Backstop to
 * {@link assertForfeitPending}: that one catches the forfeit itself; this one
 * catches any later hook resurrecting the seat. */
export function assertPendingIdentified(
  roster: readonly {
    playerIndex: number;
    userId: string | null;
    botId: string | null;
  }[],
  envelope: Envelope,
  schemaVersion: number,
): void {
  const identified = new Set(roster.filter((s) => s.userId !== null || s.botId !== null).map((s) => s.playerIndex));
  const next = envelope.next;
  if (envelope.outcome !== undefined) {
    if (next !== undefined) throw new GameBugError("A finished game cannot request another decision");
    return;
  }
  if (!next || (next.continuing !== undefined && typeof next.continuing !== "boolean") || !Array.isArray(next.required) || (next.optional !== undefined && !Array.isArray(next.optional))) throw new GameBugError("Invalid decision");
  if (next.seconds != null && (!Number.isInteger(next.seconds) || next.seconds <= 0 || !Number.isSafeInteger(next.seconds * 1000))) throw new GameBugError("Decision seconds must be a positive integer");
  const seats = [...next.required, ...(next.optional ?? [])];
  if (!seats.length || new Set(seats).size !== seats.length) throw new GameBugError("A decision needs distinct actors and at least one seat");
  for (const ghost of seats) {
    if (identified.has(ghost)) continue;
    throw new GameBugError(`Hook returned pending seat ${ghost}, which has no identity (schemaVersion ${schemaVersion}); a purged seat can never act and must not be pending`);
  }
}

// ── Same-view rule ────────────────────────────────────────────────────────────

/** Canonical JSON: deterministic serialization with object keys sorted and
 * `undefined` object values treated as absent, so two structurally equal
 * views compare byte-identical regardless of construction order. */
export function canonicalJson(value: Json | undefined): string {
  if (value === undefined || value === null) return "null";
  if (Array.isArray(value)) {
    return `[${value.map((item) => canonicalJson(item)).join(",")}]`;
  }
  if (typeof value === "object") {
    const entries = Object.keys(value)
      .sort()
      .filter((key) => value[key] !== undefined)
      .map((key) => `${JSON.stringify(key)}:${canonicalJson(value[key])}`);
    return `{${entries.join(",")}}`;
  }
  return JSON.stringify(value);
}

/** A seat's stored projection at one version: what the same-view compare
 * runs on (and what the DO persists per transition as `frames[]`). */
export interface SeatView {
  data: JsonObject;
  pendingPlayers: number[];
}

/** Compare projected decision inputs after the kernel checks the version
 * belongs to the current collection. Timing metadata does not affect legality. */
export function sameView(a: SeatView, b: SeatView): boolean {
  return canonicalJson(a.data) === canonicalJson(b.data) && canonicalJson(a.pendingPlayers) === canonicalJson(b.pendingPlayers);
}

/** Validate the installed registry and return its newest version.
 *
 * A deployment retains every published version while games may reference it,
 * so support is exactly the integer prefix `1...latest`. Gaps usually mean an
 * old rules unit was removed and would orphan a retained game; fail at startup
 * instead of discovering that through a player request. An empty registry is
 * allowed for a site- or notification-only Worker and reports latest version 0.
 */
export function latestSchemaVersion(gameModule: GameModule): number {
  // Object.keys enumerates integer indices in ascending order. Compare the
  // keys directly so aliases such as "01" cannot stand in for version 1.
  const versions = Object.keys(gameModule.versions);
  for (let index = 0; index < versions.length; index += 1) {
    const expected = index + 1;
    if (versions[index] !== String(expected)) {
      throw new Error(`gameModule.versions must be contiguous from 1; expected ${expected}, found ${versions[index]}`);
    }
  }
  return versions.length;
}
