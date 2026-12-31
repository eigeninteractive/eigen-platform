---

sidebar_position: 14
title: Account lifecycle & the cron
description: Account deletion, guest expiry and scheduled cleanup.
---

# Account lifecycle

## Deletion & guest purge share one path

`DELETE /api/engine/me` and the stale-guest sweep both run `purgeUser`.
The Worker marks the binding for deletion before resolving live games.
The guest sweep checks that the identity still belongs to a guest.

1. Leave or cancel lobbies and forfeit live games while ratings still exist.
2. In one D1 batch remove the Better Auth user, sessions, linked accounts
   and player binding. Anonymize seats and game creators, remove player
   data and delete the profile. Failed batches can be retried.
3. Remove the avatar object if present. The client clears the account's device data.

## The cron backstop

The `scheduled` handler clears expired sessions and verification records
and removes rate-limit entries older than a day. The [DO alarm](./timing.md)
owns turn timeouts. The three game and player maintenance jobs are:

- **Stale-guest purge**: anonymous accounts past an age with no recent game
  activity, torn down through `purgeUser`.
- **Abandoned-game reap**: never-started lobbies past a TTL, and untimed active
  games (which have no alarm) idle past a longer TTL, `abort`ed so they stop
  occupying the lobby and release their DO storage.
- **Read-model reconciliation**: games D1 still believes are live but has stopped
  hearing from, repaired from the authoritative Durable Object.

All three are best-effort, isolated (one failing never blocks the others), and
batch-capped so a backlog drains over days. Every window and cap is a **default
overridable via a `lifecycle` block on `createEngine`** (`guestMaxAgeMs`,
`guestInactivityMs`, `lobbyTtlMs`, `untimedActiveTtlMs`, `guestBatch`,
`reapBatch`, `deadlineGraceMs`, `mirrorStaleMs`, `reconcileBatch`).

### Why reconciliation exists

A failed background write can leave D1 behind the game. The sweep checks
overdue turns, quiet games and finishes missing their finish ID. It asks the
Durable Object to restore the roster and summary, deliver any pending finish
and repair the alarm. Maintenance records its own check time separately so
it cannot extend an idle game's lifetime.

The same repair is available for a single game through the
[operator surface](../ship-it/configure.md#the-operator-surface-optional).
