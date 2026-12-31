---

sidebar_position: 2
title: Payload types
description: Declare state, observation, action, and config once and generate immutable Dart payloads from the game contract.
---

# Payload types

One TypeScript declaration is authoritative for all four game payloads:

| Payload       | Worker uses it for            | Flutter uses it for           |
| ------------- | ----------------------------- | ----------------------------- |
| `state`       | persisted authoritative state | never received                |
| `observation` | the seat/public projection    | rendering and preview         |
| `action`      | validating submitted moves    | constructing/submitting moves |
| `config`      | validating creation settings  | creation and rendering        |

The schemas must implement both Standard Schema validation and Standard JSON
Schema emission. Zod 4 does:

```ts
import { z } from "zod";

const moveSchema = z.enum(["rock", "paper", "scissors"]).meta({ id: "Move" });
const stateSchema = z
	.object({ round: z.int(), commits: z.array(moveSchema.nullable()) })
	.meta({ id: "State" });
const observationSchema = z
	.object({
		round: z.int(),
		yourMove: moveSchema.nullable().optional(),
	})
	.meta({ id: "Observation" });
const actionSchema = z.object({ move: moveSchema }).meta({ id: "Action" });
const configSchema = z
	.object({ targetWins: z.int().min(1) })
	.meta({ id: "Config" });

export const rules: GameRules<State, Observation, Action, Config> = {
	schemas: {
		state: stateSchema,
		observation: observationSchema,
		action: actionSchema,
		config: configSchema,
	},
	// hooks…
};
```

The engine requests the Standard JSON Schema `draft-2020-12` target. It is the
current JSON Schema meta-schema and one of the two targets Standard JSON Schema
strongly recommends implementors support. Using one explicit modern dialect
keeps `$defs`, nullable unions, arrays, and references deterministic across
schema libraries instead of accepting library-specific output.

## Stay inside the portable profile

Run `pnpm run contract` from a scaffolded game's root to check both halves.
`eigen-contract` checks the TypeScript schemas at emission and reports a JSON
pointer when a schema falls outside the portable profile. The Dart generator
checks the emitted schema before generating validators. It supports
`pattern` and positive `multipleOf` constraints.

For actions with different payloads, use a discriminated union.

```ts
const action = z.discriminatedUnion("kind", [
	z.object({ kind: z.literal("pass") }),
	z.object({ kind: z.literal("bid"), amount: z.int().positive() }),
]);
```

The emitted `oneOf` needs a common required property with a distinct string
constant in every branch. Dart generates a sealed action type and a class
for each case, such as `BridgeV1ActionPass()` and `BridgeV1ActionBid(amount: 2)`.
The class supplies its own wire tag. Use an exhaustive switch to handle the
cases.

Two idioms need the portable spelling rather than the obvious one:

| Want                   | Use                                            | Not                                     |
| ---------------------- | ---------------------------------------------- | --------------------------------------- |
| a fixed-length array   | `z.array(x).length(2)`                         | `z.tuple([x, x])`                       |
| a small set of numbers | `z.int().min(0).max(1)` or `z.literal([0, 1])` | `z.union([z.literal(0), z.literal(1)])` |

`z.tuple` emits `prefixItems`, which constrains only the listed positions and
**does not bound the length at all** — the emitted schema would accept a third
element that Zod itself rejects. `z.array(x).length(n)` emits `items` with
`minItems`/`maxItems`, which says what you meant. A heterogeneous tuple has no
portable spelling; use a named object with `meta({ id })`, which generates a real
Dart class instead of a positional record.

`z.union` of literals emits a general `anyOf`, which has no single Dart type. A
nullable value is the one `anyOf` the profile accepts, because `.nullable()` emits
exactly `anyOf: [T, {"type": "null"}]` and that is equivalent to a `[T, "null"]`
type union — so `moveSchema.nullable()` is fine and needs no thought.

Keep schemas transform-free. The contract emits the **output** direction of each
schema, so a `.transform()` or `.default()` would describe something other than
what crosses the wire.

Give reusable/nested schemas stable `meta({ id: "…" })` names. These names
become stable Dart type names; wire keys themselves are preserved exactly.

The kernel validates state before commit and validates every observation after
`computeObservation`, including public/replay views. A projection bug therefore
fails at the source instead of becoming a Dart decoding mystery.

## Emit and consume the contract

The Worker owns the deterministic artifact. Default-export its module from
`src/module/index.ts` and declare its stable name:

```json
{
	"eigen": { "game": "Rps" },
	"scripts": { "contract": "eigen-contract" }
}
```

Then run:

```bash
pnpm contract
```

`@eigeninteractive/testkit` owns the executable and its `tsx` loader. By
convention it imports `src/module/index.ts`, reads fixtures from
`src/module/fixtures`, and writes `game-contract.json`. Optional `module`,
`fixtures`, and `contract` keys under `eigen` override those paths.

The artifact contains all versioned schemas and validated twin fixtures. The
Flutter app consumes that file. Install the development-only compiler once:

```bash
flutter pub add --dev eigen_codegen
```

From `app/`, generate the client payloads using the contract in `server/`:

```bash
dart run eigen_codegen:generate_payloads \
  --contract ../server/game-contract.json \
  --output lib/game/generated/payloads.dart \
  --fixtures-output test/fixtures
```

`--fixtures-output` names a generated-only directory. Generation replaces the
whole directory, removing fixtures for deleted versions; keep handwritten tests
and fixtures elsewhere. `--check` fails on missing, changed, or extra files.

The contract's top-level `game` value supplies the Dart type prefix. For
example, `"game": "Example Game"` emits `ExampleGameV1Observation`,
`ExampleGameV1Action`, `ExampleGameV1Config`, and
`ExampleGameV1RulesBase`. The scaffolder derives that value from its one
lowercase kebab-case game slug. A hand-created project controls it through
`package.json`'s `eigen.game`.

For each version the generator emits immutable classes/enums and a typed
abstract rules base containing all payload parsing and serialization. Extend
that base in the Dart rules unit:

```dart
class RpsRulesV1 extends RpsV1RulesBase {
  // legality, optional preview, and UI remain handwritten
}
```

Every version includes its number: version 1 uses `RpsV1RulesBase`, version 2
uses `RpsV2RulesBase`, and so on. The generated base is replaced whenever the
contract is regenerated, while the subclass remains entirely game-owned.
The generator and its `code_builder`/`dart_style` implementation dependencies
ship only in the development package `eigen_codegen`; they do not enter the
runtime app. Generated types import the supported `eigen_flutter` barrel.

Unknown fields are ignored while known fields are decoded strictly. That is the
useful read-side balance: additive object fields survive an older app, while a
game-payload enum or incompatible shape still selects a new game
`schemaVersion`. The engine API's generated transport enums separately carry an
`unknownDefaultOpenApi` read fallback so additive engine enum values do not
crash an installed app.

The fallback is read-only. Never serialize an unknown sentinel as an action;
the generated action enum has no such member.

## Modelling the observation

The client never receives `state`. `computeObservation` returns the exact
audience-safe shape and the observation schema describes every allowed
projection. For example, live RPS may include `yourMove`, while a finished
public replay includes both commits. One observation schema can model that with
optional audience-specific fields.

Nothing confidential should be removed by Flutter UI logic. If a value must be
hidden, it must not appear in the observation bytes.

## Drift policy

Commit the contract and generated Dart. CI regenerates both and fails on a diff.
This catches schema changes, fixture drift, wire-key mismatches, and stale
generated payloads without requiring the Worker and app to share a repository.
