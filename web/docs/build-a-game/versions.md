---

sidebar_position: 12
title: Changing a shipped game
description: "What to do when rules change after players use them: publish an immutable new version and retain every earlier version while games exist."
---

# Changing a shipped game

Each match keeps the `schemaVersion` it was created with. The Worker and
Flutter app select that version for play, offline sync and replay.

## What counts as breaking

Create a new rules version if a change would alter recorded behaviour, legal
actions, hidden information, or the interpretation of stored state. Adding a
game action or enum case can be breaking even when the JSON shape stays the same.

A compatible fix can stay in the same version. For a new field, check that old
records still decode when the field is absent and older clients can safely
ignore it. A required nullable field still requires the key.

Before you have data to retain, edit v1 directly. Once games must survive
updates, keep a fixture from each released version.

## Retain every published version

1. Add a TypeScript rules unit for the next integer. Share unchanged code
   only when future edits will preserve the old behaviour.
2. Register both units, for example `versions: { 1: rulesV1, 2: rulesV2 }`.
3. Regenerate the contract and Dart payloads with `pnpm run contract` in the
   generated project. Register the matching Dart rules, board and any local
   bot implementation alongside the old ones.
4. Run the fixtures for both versions. Resume an older match, replay a
   finished one and sync a game played offline.

Keep every version from 1 through the latest. Finished games still need
their original projections, and an offline game may arrive long after an
update. The Worker and contract exporter reject gaps.

## How an old client is protected

A client supports every game through `GameModule.latestSchemaVersion`.
The lobby offers an update for a newer game on supported platforms. The
server checks the version before assigning a seat. Compatible matches
remain accessible.

## Creating: the newest version, and only that one

Every **new online game**, including a solo game with a server bot, requires
the client's latest rules version to match the Worker's. An older app gets
`clientUpdateRequired`. An app ahead of its server gets `serverUpdateRequired`.
There is no version selection or discovery request.

Two operations recover games that already exist:

- After a lost response, retry with the same account, `creationId` and
  normalized inputs. A committed creation returns the original game even
  after a rules upgrade. Reusing the ID with different inputs is a conflict.
- A device can upload a game it already played under any retained rules
  version. The Worker validates its moves under that version.

See [upgrading a deployed game](../ship-it/deploy-the-worker.md#upgrading-a-deployed-game)
for rollout order and [compatibility](../reference/compatibility.md) for changes
to the engine's HTTP and socket contracts.
