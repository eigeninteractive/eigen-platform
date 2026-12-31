---

sidebar_position: 12
title: Failure model
description: Retry only operation-specific idempotent work, resynchronize ambiguous client outcomes, and repair derived state from the Durable Object.
---

# Failure model

The engine retries only an operation whose own semantics make repetition safe.
There is no universal command identity and no assumption that a failed request
did nothing.

The main automatic retry is a **background D1 mirror write** (roster and
summary). These writes use absolute
values re-derivable from the DO at any time, and they have no reconciliation
ambiguity: a single transient blip would otherwise leave the read model stale
until reconciliation.

The client sends a game command once. A timeout, lost response or server
failure can follow a commit. For an existing game the client requests the
authoritative session and feeds it through the same queue as socket updates.
It preserves the original error if the refresh also fails. Retrying the same
creation from the dialog reuses its `creationId`.

The remaining recovery paths are operation-specific:

- A lost **bot wake** or **push** is backstopped by the turn deadline / the app
  catching up on open; neither is a correctness dependency.
- A failed **D1 finish-apply** leaves the outbox row in place. The alarm or
  reconciliation retries delivery with the same `finish_id`.
- A **duplicate finish-apply** is a no-op through its internal `finish_id`.
- Start, cancel, join, and leave converge on their lifecycle or membership
  state rather than storing generic command results.
- A **lost `setAlarm`** after its deadline committed is repaired by the next
  command of any kind, because the alarm is derived from committed state rather
  than tracked beside it (see [Timing](./timing.md)).
- A **crashed deletion** never half-deletes (the games → atomic D1 purge order; see
  [Account lifecycle](./account-lifecycle.md)).
- **D1 mirror staleness** is accepted by design: the DO is the truth, and a
  stale summary only ever costs a lobby a clean late rejection.
- A **local game's import batch rejecting a transition** is not treated as a
  transport failure to retry: everything before the rejection is already
  committed and permanent, and the rejection itself means the device's Dart
  rules and the server's TypeScript rules disagreed about the same move. That
  is a twin bug, so the client marks the record `diverged` and shows the
  server's copy rather than resolving the disagreement in either side's favor.
  See [Offline play](../build-a-game/offline-play.md).

Post-commit DO effects run as self-catching promises. A genuine server fault, a
game-hook bug, or a storage failure surfaces as a 500 and is logged; it never
partially commits the authoritative transition because the decision and SQLite
write are one synchronous transaction.
