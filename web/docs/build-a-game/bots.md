---

sidebar_position: 7
title: Bots
description: Writing an engine bot brain, a move function that ships inside your game module.
---

# Bots

A bot needs a name in the [registry](../ship-it/configure.md#registering-bots)
and code that chooses legal moves. The starter game includes `example-bot`.
Its TypeScript and Dart implementations both add one to the counter.

The launcher loads `server/seed.sql` into local D1. Replace that file with
your own sample data or delete it if you have no bots. Removing the file
does not erase existing rows. Deployment never runs the local seed.

## Writing an engine bot

Add a function to the game module's `botActions` map under the registered username.

```ts
readonly botActions: Record<string, BotAction<Action, Observation, Config>> = {
  // keyed by the bot's registry `username`
  "rps-random": ({ rng }) => {
    const moves: Move[] = ["rock", "paper", "scissors"];
    return { move: moves[Math.floor(rng.next() * moves.length)] };
  },
};
```

A required bot must return a legal move. An optional bot can return `null` to
decline without committing an action. Check whether the bot's seat is in
`observation.pendingPlayers` to distinguish the two. External wake payloads
include `canReact`.

When a seated engine bot is due, the engine resolves its row → `username` → this
function, runs it post-commit, and self-applies the returned move as that seat's
action, validated against `schemas.action` exactly like a human's (an illegal
bot move fails that seat's turn and the deadline backstops it; it can't corrupt
the game). The brain sees only its seat's observation, the same fog a human
gets, so a bot can't read hidden state.

Notes:

- **Several bots, one brain.** Personalities that share behaviour point their
  usernames at the same function and differ by their per-row `botConfig`
  (difficulty, style). Distinct behaviour is a distinct entry.
- **`rng` is deterministic** per (game, version, seat) for reproducible tests,
  but replay uses the _recorded_ move, so the brain needn't be pure.
- **External and local bots** are not written in the game module: `external`
  bots are hosted elsewhere and woken over a signed webhook; `local` bots run
  entirely on the device, from a Dart brain declared on the version's
  `LocalGameRules.botActions`, keyed by the same `username` as this map. See
  [Offline play](./offline-play.md).

## The client half

For a **server** game there is almost none, and that is the point:
**client-side bots do not decide anything**. Every bot is seated and dispatched
by the server, so a game screen renders a bot seat exactly like a human one:
same `PlayersContext` entry, same avatar (with a bot badge), same frames
arriving over the same socket. Do not branch on seat type to decide whether to
show identity.

For a **local** game the picture is different: the human's only opponents are
on-device bots, and their brains are real Dart code you write, keyed by
username exactly like the map above. See
[Offline play](./offline-play.md#opt-in-the-local-unit).

| `type`     | Brain runs                                                  | You write it                                   |
| ---------- | ----------------------------------------------------------- | ---------------------------------------------- |
| `engine`   | In this module's `botActions`, dispatched by the server     | ✅ here, TypeScript                            |
| `local`    | In the version's `LocalGameRules.botActions`, on the device | ✅ see [Offline play](./offline-play.md), Dart |
| `external` | On a service you host, woken over a signed webhook          | ❌ not in the game module                      |

The Dart `botSeatable` twin filters the bot picker locally with no network
call, for both server and local seating. It is display-only; the server
enforces the same rule before seating either way.

The one constraint that reaches the creation UI is that **a game seating a
server-dispatched bot must be timed**, because bot dispatch is single-attempt,
so the turn deadline is the only thing that resolves a bot which never moves.
A local game is always untimed and needs no such backstop: nothing dispatches
its bots, so there is nothing to wedge. See [Creation UI](./creation-ui.md).

Registering the bot row is an operator task; see
[Registering bots](../ship-it/configure.md#registering-bots). For the
transport and HMAC details of external bots, see [Bots](../how-it-works/bots.md).
