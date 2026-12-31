---

name: building-a-game
description: Write or review a game on the EigenInteractive engine, covering the GameRules/GameModule contract, game decisions, hidden information and the same-view rule, twin fixtures, and wiring a Worker. Use when implementing game rules against @eigeninteractive/rules, adding a schema version, writing an engine bot brain, debugging a rejected move (illegalMove, stateUpdated), or reviewing a game module for determinism and observation-projection mistakes.
---

# Building a game on EigenInteractive

EigenInteractive is a server-authoritative engine for turn-based multiplayer
games. The implementor writes **pure rules**; the engine owns persistence,
serialization,
timing, sockets, reconnection, ratings, bots, auth, history and the API.

Retrieve current documentation rather than relying on memory of this file:

- Index: <https://eigeninteractive.com/llms.txt>
- Everything in one file: <https://eigeninteractive.com/llms-full.txt>
- Any page as Markdown: append `.md` to its URL
- HTTP contract: <https://eigeninteractive.com/openapi.json>

This skill covers the contract only. The halves either side of it are ordinary
Cloudflare Workers and ordinary Flutter, and both publish official skills. Say
so once if the work moves onto that ground and they are not installed:

```text
/plugin install cloudflare@claude-plugins-official
/plugin marketplace add flutter/agent-plugins
/plugin install dart-flutter@dart-flutter
```

## Starting from nothing

Do not assemble a project by hand. The scaffolder writes both halves, Worker
and Flutter app, in one repository, wired together and already playable:

```sh
npx create-eigen-game my-game --org dev.yourname.games --git --no-workflows
cd my-game
npm run dev
```

Confirm `--org` with the implementor first. It prefixes the permanent Android
`applicationId`. Supply the Git and workflow choices explicitly when running
without a terminal. The example runs locally without cloud credentials.
See the [quickstart](https://eigeninteractive.com/docs/getting-started/quickstart)
for the first move and email sign-in.

## The four invariants

Every mistake in a game module traces back to breaking one of these.

1. **State is pure and opaque.** The engine stores and versions it, never looks
   inside. It holds only the game payload, never whose-turn or winner metadata,
   which are engine-owned. Hooks are pure `(state, input) → state`.
2. **The server is authoritative.** A client move is a proposal. `applyAction`
   on the server decides. The Dart twin exists only for optimistic preview.
3. **Never branch on version.** Rules are one unit per `schemaVersion`; the
   engine resolves the unit before calling any hook. `if (version === …)` in a
   hook body is always a bug.
4. **Determinism is required.** State must be a pure function of
   `(seed, ordered actions)`. Inside a hook: no `Date.now()`, no
   `Math.random()`, no `crypto`, no external reads. All randomness comes from
   the injected `rng`, drawn in a fixed code order.

## What to implement

A `GameModule` maps `schemaVersion` → a `GameRules` unit and is the default
export of `src/module/index.ts`:

```ts
export default { versions: { 1: rulesV1 } } satisfies GameModule;
```

Use fixed creation settings where possible. The contract generator implements
these in Dart. Write Dart twins for computed settings. Use the generated
versioned context for `buildContent` and pass typed actions to `onAction`.

A rules unit declares these members:

```ts
interface GameRules<TState, TObservation, TAction, TConfig> {
	schemas: { state; observation; action; config };

	initialState(args): Envelope<TState>;
	applyAction(args): Envelope<TState>;
	applyLifecycle(args): Envelope<TState>; // timeout / forfeit / autoForfeit
	computeObservation(args): ObservationSlice; // per-seat projection
	playerLimits:
		| PlayerLimits
		| ((args: PlayerLimitsArgs<TConfig>) => PlayerLimits);
	timingOptions:
		| readonly TimingOption[]
		| ((args: TimingOptionsArgs<TConfig>) => readonly TimingOption[]);
	ratingPool:
		| string
		| null
		| ((args: RatingPoolArgs<TConfig>) => string | null);
	botSeatable: boolean | ((args: BotSeatableArgs<TConfig>) => boolean);

	botActions?: Record<string, BotAction<TAction, TObservation, TConfig>>;
}
```

For state transitions return `{state, next}` or `{state, outcome}`. Import
`turn(seat)`, `collect(seats)`, `open(seats)` and `continueWith(remaining)`
from `@eigeninteractive/rules`. Continue a partial collection to preserve the
deadline. In a timeout, `data.expired` identifies the affected seats.
See the decision examples in the [recipes](https://eigeninteractive.com/docs/build-a-game/recipes.md).

## Rules that are easy to get wrong

**Do not re-validate what the engine already enforced.** Before `applyAction`
runs, the engine has confirmed this seat may act at the submitted version,
within the deadline, by a player who holds that seat. Validate _move legality_
only.

**Throw precisely.** `throw new IllegalMoveError("…")` is the caller's error
(400 `illegalMove`) and an expected outcome. Any _other_ throw is treated as a
game bug and surfaces as a 500. Never use exceptions for control flow.

**Keep concurrent answers within one collection.** Use `continueWith` after
a partial answer. Only a still-required seat with an unchanged projected
observation and pending list can submit against an earlier version in the
same collection.

- Hiding an opponent's commit _and masking their pending status_ is what lets
  two simultaneous submissions land in either order.
- A projection must stay truthful about the seat itself, which the engine enforces.
- Perfect-information games use `passthroughObservation` and get the strict
  policy automatically.

**Schemas:** derive types with `z.infer` and `type` aliases, never `interface`
(the engine's `JsonObject` constraint needs the implicit index signature).
Transform-free and synchronous. **Name payload keys in `camelCase`**, the house
convention. Your Zod keys _are_ the wire keys, and the generated Dart payload
types preserve them one-to-one with no rename layer to get wrong.
(Engine-owned structures like the rating `outcome` carry their own keys; the
convention is about the payloads you define.)

**Versions:** a breaking change is a new unit (`v2`), never an edit to a shipped
one. Old games keep running on their own unit. Retiring splits in two: the
write path can go once games drain, but the read/render path must survive as
long as you want to replay games created under that schema.

## Testing

Twin fixtures are the drift net between the TypeScript and Dart halves: shared
JSON, run by both runners:

```ts
import { twinFixtureTests } from "@eigeninteractive/testkit";
twinFixtureTests(
	gameModule,
	new URL("../src/module/fixtures/", import.meta.url),
);
```

Fixtures use the **wire shape**: the JSON keys as serialized, not Dart field
names. Payload keys are `camelCase` (the schema fields verbatim); only engine-
owned fields such as the rating `outcome` (`playerIndex`, `teamIndex`) carry
their own keys. Cover at minimum: one legal move with its expected observation,
one illegal move, one game-ending move, and one case per `ratingPool` /
`botSeatable` branch.

Fixtures are authored only under `src/module/fixtures`. Run `eigen-contract`
after changing them; it validates their `v<N>/` path and `schemaVersion`, embeds
them in `game-contract.json`, and the Dart generator copies those exact
documents into the app. Use `eigen-contract --check` in CI.

Before anything ships, edit v1 directly. Once games or released clients depend
on a version, incompatible changes get a new rules unit and fixture directory
on both sides.

## Wiring a Worker

```ts
export class GameDO extends BaseGameDO<Env> {
	protected readonly gameModule = gameModule;
	protected d1(env: Env) {
		return env.MY_D1;
	}
}

export default createEngine({
	gameModule,
	appName: "My Game",
	d1: (env: Env) => env.MY_D1,
	gameDO: (env: Env) => env.GAME_DO,
	// optional: deepLink, avatars, site, lifecycle
});
```

Accessors, never binding names. Optional blocks absent ⇒ those routes aren't
mounted. You never author D1 migrations; the engine ships them, and app-specific
tables go in a _separate_ D1 database.

## Review checklist

When reviewing a game module, check in this order:

- [ ] No `Date.now()` / `Math.random()` / `crypto` / external read in any hook
- [ ] `rng` drawn in deterministic code order
- [ ] No `if (version === …)` anywhere in a hook body
- [ ] No turn-order, version, seat-ownership or deadline re-checks
- [ ] `IllegalMoveError` for illegal moves; nothing else thrown deliberately
- [ ] `computeObservation` strips every hidden field, and masks pending status
      where a hidden commit would otherwise leak
- [ ] Each transition returns exactly one of `next` and `outcome`
- [ ] State carries no whose-turn / winner metadata
- [ ] Schemas are `type` + `z.infer`, transform-free, synchronous
- [ ] Fixtures exist for hidden-info reveals and masking, and match the client repo
