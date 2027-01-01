---

sidebar_position: 1
title: The contract
description: A game is two same-keyed registries, a TypeScript one that decides and a Dart one that draws. What you write, member by member, and what the engine owns.
---

# What a game is

A game is **two same-keyed registries**, one per language:

- a **TypeScript `GameModule`** in your Worker: the rules that decide;
- a **Dart `GameModule`** in your app: the codec and the screen that draws.

Everything else is the engine's: persistence, serialization, timing, sockets,
reconnection, ratings, bots, auth, history, the API, and the game's website. You
never touch a database, a Durable Object, a migration, or a socket.

The Worker imports the decision helpers and rules types from
[`@eigeninteractive/rules`](../reference/typescript/rules.md). The app uses
the generated Dart base class and `eigen_flutter`.

## Four facts that shape everything you write

1. **Keep game semantics in state.** Store the board, phase, scores and
   unresolved effects there. Return `next` to request input or `outcome` to
   finish. Eigen handles versions, clocks and eligibility.

2. **The server decides; the client proposes.** A move is validated by _your_
   `applyAction` on the server. If it is illegal you throw and the engine rejects
   it. The Dart half also checks legality, but only to grey out a button, and the
   server's answer is the truth.

3. **You never branch on version.** Rules are organised one unit per
   `schemaVersion`, on both sides. The engine resolves a game's version once and
   calls that unit; your hook bodies only ever see their own version's shapes.

4. **Determinism is required.** State must be a pure function of `(seed, ordered
   moves)`. Randomness comes from an engine-provided, replay-stable `rng`. This
   is what makes history, reconnection and preview work, so no `Date.now()`, no
   `Math.random()`, no external reads inside a hook.

## The two halves, member by member

| Member                                                                              | TypeScript `GameRules`                    | Dart `GameRules`                                                                                                                             |
| ----------------------------------------------------------------------------------- | ----------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| `schemas` (the payload contracts)                                                   | ✅ Standard JSON Schema capable schemas   | ✅ generated payload types and rules base                                                                                                    |
| `initialState`, `applyAction`, `applyLifecycle`, `computeObservation`               | ✅ authoritative                          | ❌ the client consumes observations, it does not produce them                                                                                |
| `isValidAction`                                                                     | ❌ `applyAction` _is_ the check           | ✅ UX-only transcription of its legality half                                                                                                |
| `previewAction`                                                                     | ❌ `applyAction` is the truth             | Optional. Defaults to `null`.                                                                                                                |
| `buildContent`                                                                      | ❌                                        | ✅ the screen                                                                                                                                |
| `playerLimits`                                                                      | Enforces the seat range                   | Sizes the creation controls                                                                                                                  |
| `timingOptions`                                                                     | Enforces timing choices                   | Offer corresponding choices in the creation UI                                                                                               |
| `ratingPool`, `botSeatable`                                                         | ✅ enforced                               | ✅ display-only twin                                                                                                                         |
| `botActions` (bot brains)                                                           | ✅ server-side, dispatched by the engine  | ✅ optional twin, keyed by the same usernames, for [offline play](./offline-play.md)                                                         |
| `local` (`initialState`/`applyAction`/`applyLifecycle`/`computeObservation`, again) | ✅ same four hooks, already authoritative | ✅ optional `LocalGameRules` unit transcribing them; absence means no on-device bots for this version. See [Offline play](./offline-play.md) |

[Shared fixtures](./testing.md) check the behavior covered by your cases.
Implement the four [creation hooks](./creation-ui.md) on each platform.
The Worker enforces them and Flutter evaluates them locally.

## The TypeScript half

A `GameModule` is a map from `schemaVersion` to a `GameRules` unit:

```ts
import type { GameModule } from "@eigeninteractive/rules";
import { rulesV1 } from "./v1.js";

export default {
	versions: { 1: rulesV1 },
} satisfies GameModule;
```

Each version declares its payload schemas and hooks.

```ts
interface GameRules<TState, TObservation, TAction, TConfig> {
	schemas: { state; observation; action; config }; // validation + JSON Schema

	initialState(args): Envelope<TState>; // seed a new game
	applyAction(args): Envelope<TState>; // a player's move
	applyLifecycle(args): Envelope<TState>; // timeout / forfeit
	computeObservation(args): ObservationSlice; // per-seat view (fog)
	playerLimits(args: PlayerLimitsArgs<TConfig>): PlayerLimits;
	timingOptions(args: TimingOptionsArgs<TConfig>): readonly TimingOption[];
	ratingPool(args: RatingPoolArgs<TConfig>): string | null;
	botSeatable(args: BotSeatableArgs<TConfig>): boolean;

	botActions?: Record<string, BotAction<TAction, TObservation, TConfig>>; // in-engine bot brains
}
```

Author each unit as a literal or class typed
`GameRules<State, Observation, Action, Config>` so you get full type-checking,
then register it
in the `versions` map. No base class, no lifecycle to manage.

## The Dart half

The same keys, and the members from the right-hand column above:

```dart
class RpsRulesV1 extends RpsV1RulesBase {
  const RpsRulesV1();

  // Legality: the transcribed legality half of the TypeScript applyAction.
  @override
  bool isValidAction({
    required RpsV1Observation obs,
    required List<int> pending,
    required RpsV1Action data,
    required int playerIndex,
    required RpsV1Config config,
  }) => pending.contains(playerIndex) && !obs.committedBy(playerIndex);

  @override
  Widget buildContent(RpsV1Context context) =>
      MatchScaffold(child: RpsBoard(context: context, rules: this));

  @override
  PlayerLimits playerLimits(RpsV1Config config) =>
      const PlayerLimits(minPlayers: 2, maxPlayers: 2);

  @override
  Map<String, TimingModeConfig> timingOptions(RpsV1Config config) =>
      const {'Untimed': UntimedConfig()};

  @override
  bool botSeatable(BotSeatableArgs<RpsV1Config> args) => true;

  @override
  String? ratingPool(RatingPoolArgs<RpsV1Config> args) =>
      args.access == GameAccess.public ? 'standard' : null;
}
```

…registered in a Dart `GameModule`, which also carries the version-independent
creation and About UI:

```dart
class RpsModule extends GameModule {
  const RpsModule();

  @override
  Map<int, GameRules> get versions => const {1: RpsRulesV1()};

  // …defaultConfig, buildCreationConfig, buildRules: see Creation UI.
}
```

Four things that are easy to get wrong on this side:

- Gate a move on `context.canAct`, then check its legality in
  `isValidAction`. Use `frame.canReact` for an optional response and
  `frame.pendingPlayers` for visible seats that owe a move.
- **`playerIndex` is passed to every game** even when unused, so the contract
  stays uniform. Chess needs it (piece ownership); tic-tac-toe does not.
- **Turn-gating, game-over and winner derivation are engine facts**, surfaced as
  `context.canAct`, `gameStatus` and `outcomes`. Never re-derive them.
- **The rules unit carries no player metadata.** Seat counts come from
  `playerLimits`. Identities arrive via `PlayersContext`.

## One game dependency, one import

Game rules and presentation depend on **`eigen_flutter` alone** and import
**only its game-facing barrel**:

```dart
import 'package:eigen_flutter/eigen_flutter.dart';
```

Never `package:eigen_api/…`, which is a generated build artifact rewritten
wholesale, and never a deep path into `lib/`. The barrel re-exports the wire
vocabulary a game renders from (`GameStatus`, `Outcome`, `Player`, `Seat`,
`Frame`, …) while keeping the generated `*Api` classes and their HTTP plumbing
out of your namespace:

> **Naming a type is part of the contract; calling the server is not.**

The app composition root may additionally depend on an integration package such
as `eigen_firebase`; game modules never do.

## What the engine owns, and you never reimplement

- **Persistence & serialization**: the per-game Durable Object, its SQLite, the
  input gate, versioning, idempotent retries.
- **The waiting room**: create, join (by id or code), leave, cancel, add-bot,
  start; short codes; guest and friends-access gating.
- **Sockets & reconnection**: one socket per game carrying one message kind,
  the per-seat session snapshot; gap recovery by range fetch.
- **Timing**: deadlines, the chess-clock bank, the grace window, the durable
  alarm.
- **Ratings**: OpenSkill, the concurrency-safe CAS, pools, history. You only
  choose the pool via `ratingPool`.
- **Identity & auth**: Better Auth session verification, provisioning, guests,
  account deletion.
- **History & replay**: the immutable transition log, compaction, and the replay
  path (your `computeObservation` is reused to project it).
- **The whole app shell**: sign-in, home, lobby, friends, profile, settings,
  history, replay, offline UX, push registration, deep links, analytics.
- **Bots infrastructure**, **avatars**, and the entire **HTTP/OpenAPI surface**.

:::tip[A useful smell test]

If you find yourself reaching for a database, a socket, a clock, or a lock inside
a hook, stop. The engine already did it, and doing it in a hook would break
determinism.

:::
