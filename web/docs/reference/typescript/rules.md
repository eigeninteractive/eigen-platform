# @eigeninteractive/rules

`@eigeninteractive/rules`: the contract a game implements. A `GameModule` bundles one
`GameRules` unit per schema version; the engine calls its hooks and never
inspects game state directly. This package is types plus a couple of
helpers: it has no runtime dependencies and pulls in no engine code.

## Classes

### IllegalMoveError

Defined in: [server/packages/rules/src/helpers.ts:14](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/helpers.ts#L14)

Thrown by a game's `applyAction` to reject a move that breaks the rules.
the *expected* failure of the hook (a mis-tap, a client bug), rendered to
the caller as their error. Anything else a hook throws is treated as a game
bug and surfaces as a server error. Domain-level on purpose: the game
states "this move is illegal", the engine owns the transport mapping.

#### Extends

- `Error`

#### Constructors

##### Constructor

```ts
new IllegalMoveError(message?): IllegalMoveError;
```

Defined in: web/node\_modules/.pnpm/typescript@6.0.3/node\_modules/typescript/lib/lib.es5.d.ts:1080

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `message?` | `string` |

###### Returns

[`IllegalMoveError`](#illegalmoveerror)

###### Inherited from

`Error.constructor`

##### Constructor

```ts
new IllegalMoveError(message?, options?): IllegalMoveError;
```

Defined in: web/node\_modules/.pnpm/typescript@6.0.3/node\_modules/typescript/lib/lib.es5.d.ts:1080

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `message?` | `string` |
| `options?` | `ErrorOptions` |

###### Returns

[`IllegalMoveError`](#illegalmoveerror)

###### Inherited from

`Error.constructor`

***

### PortableSchemaError

Defined in: [server/packages/rules/src/portable-schema.ts:63](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L63)

Thrown by [assertPortableSchema](#assertportableschema); carries every violation found.

#### Extends

- `Error`

#### Constructors

##### Constructor

```ts
new PortableSchemaError(label, violations): PortableSchemaError;
```

Defined in: [server/packages/rules/src/portable-schema.ts:64](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L64)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `label` | `string` |
| `violations` | readonly [`PortableSchemaViolation`](#portableschemaviolation)[] |

###### Returns

[`PortableSchemaError`](#portableschemaerror)

###### Overrides

`Error.constructor`

#### Properties

##### label

```ts
readonly label: string;
```

Defined in: [server/packages/rules/src/portable-schema.ts:65](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L65)

##### violations

```ts
readonly violations: readonly PortableSchemaViolation[];
```

Defined in: [server/packages/rules/src/portable-schema.ts:66](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L66)

## Interfaces

### ApplyActionArgs

Defined in: [server/packages/rules/src/contract.ts:137](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L137)

#### Extends

- `HookContext`\<`TConfig`\>

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tstate"></a> `TState` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-taction"></a> `TAction` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:128](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L128)

###### Inherited from

`HookContext.config`

##### data

```ts
data: TAction;
```

Defined in: [server/packages/rules/src/contract.ts:140](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L140)

##### pending

```ts
pending: number[];
```

Defined in: [server/packages/rules/src/contract.ts:139](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L139)

##### playerIndex

```ts
playerIndex: number;
```

Defined in: [server/packages/rules/src/contract.ts:141](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L141)

##### rng

```ts
rng: Rng;
```

Defined in: [server/packages/rules/src/contract.ts:143](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L143)

Deterministic per-transition RNG. See [Rng](#rng-4).

##### state

```ts
state: TState;
```

Defined in: [server/packages/rules/src/contract.ts:138](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L138)

***

### ApplyLifecycleArgs

Defined in: [server/packages/rules/src/contract.ts:155](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L155)

#### Extends

- `HookContext`\<`TConfig`\>

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tstate-1"></a> `TState` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig-1"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:128](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L128)

###### Inherited from

`HookContext.config`

##### data

```ts
data: LifecycleAction;
```

Defined in: [server/packages/rules/src/contract.ts:160](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L160)

##### pending

```ts
pending: number[];
```

Defined in: [server/packages/rules/src/contract.ts:159](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L159)

All outstanding responses. For timeout, data.expired identifies the
affected subset. For a forfeit, data.playerIndex identifies the actor.

##### rng

```ts
rng: Rng;
```

Defined in: [server/packages/rules/src/contract.ts:162](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L162)

Deterministic per-transition RNG. See [Rng](#rng-4).

##### state

```ts
state: TState;
```

Defined in: [server/packages/rules/src/contract.ts:156](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L156)

***

### BotActionArgs

Defined in: [server/packages/rules/src/contract.ts:282](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L282)

A seated engine bot's turn to move, passed to the matching entry in
[GameRules.botActions](#botactions). The brain runs inside the game's Durable
Object post-commit and sees exactly what a human at this seat would
(`observation`, the same fog-of-war projection, so a bot cannot read hidden
state its seat may not); `botConfig` is that bot registry row's declared
knob (difficulty, personality). The engine self-applies the returned move as
this seat's action, validated against `schemas.action` exactly like a human
move. `rng` is deterministic per (game, version, seat) for reproducible
tests, but the chosen move is what gets logged, so the brain need not be
pure (replay uses the recorded action, never re-runs the brain).

#### Extends

- `HookContext`\<`TConfig`\>

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tobservation"></a> `TObservation` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig-2"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### botConfig

```ts
botConfig: JsonObject;
```

Defined in: [server/packages/rules/src/contract.ts:284](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L284)

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:128](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L128)

###### Inherited from

`HookContext.config`

##### observation

```ts
observation: ObservationSlice<TObservation>;
```

Defined in: [server/packages/rules/src/contract.ts:283](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L283)

##### playerIndex

```ts
playerIndex: number;
```

Defined in: [server/packages/rules/src/contract.ts:285](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L285)

##### rng

```ts
rng: Rng;
```

Defined in: [server/packages/rules/src/contract.ts:286](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L286)

***

### BotSeatableArgs

Defined in: [server/packages/rules/src/contract.ts:255](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L255)

A candidate bot seating, passed to [GameRules.botSeatable](#botseatable).
`gameConfig` is parsed against the game's version schema; `botConfig` is the
bot's declared capabilities: game-owned but unversioned by the game
schemas, so it stays opaque.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tconfig-3"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### botConfig

```ts
botConfig: JsonObject;
```

Defined in: [server/packages/rules/src/contract.ts:257](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L257)

##### gameConfig

```ts
gameConfig: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:256](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L256)

***

### ComputeObservationArgs

Defined in: [server/packages/rules/src/contract.ts:181](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L181)

#### Extends

- `HookContext`\<`TConfig`\>

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tstate-2"></a> `TState` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-taction-1"></a> `TAction` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig-4"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### cause

```ts
cause: TransitionCause<TAction>;
```

Defined in: [server/packages/rules/src/contract.ts:193](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L193)

What produced `state`. See [TransitionCause](#transitioncause). Shared across the
per-seat fan-out; per-seat filtering of what it reveals is this hook's
job.

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:128](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L128)

###### Inherited from

`HookContext.config`

##### isReplay

```ts
isReplay: boolean;
```

Defined in: [server/packages/rules/src/contract.ts:196](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L196)

TRUE only when projecting a finished game for replay, where hidden-info games
may reveal opponent state.

##### participantCount

```ts
participantCount: number;
```

Defined in: [server/packages/rules/src/contract.ts:189](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L189)

##### pending

```ts
pending: number[];
```

Defined in: [server/packages/rules/src/contract.ts:183](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L183)

##### playerIndex

```ts
playerIndex: number | null;
```

Defined in: [server/packages/rules/src/contract.ts:188](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L188)

The seat this projection is for, or `null` for a viewer (a non-participant
replaying a public game). A viewer projection only ever occurs with
`isReplay` true (a public finished game), so a game may safely reveal the
full post-game view for it.

##### state

```ts
state: TState;
```

Defined in: [server/packages/rules/src/contract.ts:182](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L182)

***

### ContentForCreateArgs

Defined in: [server/packages/rules/src/contract.ts:268](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L268)

Input to the pure commercial-content extraction hook.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tconfig-5"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:269](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L269)

***

### ContentForCreateResult

Defined in: [server/packages/rules/src/contract.ts:261](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L261)

A game-owned content resource selected by validated creation config.

#### Properties

##### collection

```ts
collection: string;
```

Defined in: [server/packages/rules/src/contract.ts:262](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L262)

##### id

```ts
id: string;
```

Defined in: [server/packages/rules/src/contract.ts:263](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L263)

##### ownership

```ts
ownership: "creator" | "eachParticipant" | "viewer";
```

Defined in: [server/packages/rules/src/contract.ts:264](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L264)

***

### DecisionOptions

Defined in: [server/packages/rules/src/contract.ts:79](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L79)

Timing for a fresh decision. Omit seconds to use the game timing, or
pass null to leave it untimed. Optional actors never drain a bank.

#### Properties

##### optional?

```ts
optional?: number[];
```

Defined in: [server/packages/rules/src/contract.ts:81](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L81)

##### seconds?

```ts
seconds?: number | null;
```

Defined in: [server/packages/rules/src/contract.ts:80](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L80)

***

### GameModule

Defined in: [server/packages/rules/src/contract.ts:434](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L434)

The complete game-specific surface: the same-named twin of the Dart
`GameModule` (whose extras are client-only creation/about UI). Implement
this once per app and pass it to `createEngine`; the engine owns all
version dispatch, so every request resolves the game's `schemaVersion`
entry from [versions](#versions) and invokes that unit's hooks. Game code never
branches on version.

#### Properties

##### versions

```ts
versions: Record<number, AnyGameRules>;
```

Defined in: [server/packages/rules/src/contract.ts:443](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L443)

The [GameRules](#gamerules) units keyed by `schemaVersion`: exactly the
contiguous prefix `1..latest` this build ships. New games always use the
latest entry, while loading a retained game resolves its stored version.
Old entries stay installed for as long as retained games reference them.
The
value type is [AnyGameRules](#anygamerules); each entry is authored against its
concrete payload types and erased here; safe because the engine parses
each payload with the same entry's schemas before invoking its hooks.

***

### GameRules

Defined in: [server/packages/rules/src/contract.ts:326](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L326)

Everything one `schemaVersion` of a game needs: the payload contracts plus
all hooks, narrowly typed to that version's shapes.

The type parameters are the version's payload types, inferred from the
schemas in [schemas](#schemas) (`z.infer<typeof stateSchema>` etc., using `type`
aliases, not `interface`s). The engine parses every payload with this
unit's schemas before invoking its hooks, so hook bodies never see
unvalidated JSON, and never another version's shape. When rules or shapes
change incompatibly, ship a new `GameRules` under the next version key
(reusing unchanged pieces by import) instead of branching inside hooks.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tstate-3"></a> `TState` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tobservation-1"></a> `TObservation` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-taction-2"></a> `TAction` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig-6"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### botActions?

```ts
botActions?: Record<string, BotAction<TAction, TObservation, TConfig>>;
```

Defined in: [server/packages/rules/src/contract.ts:405](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L405)

Optional: the in-DO bot brains, **keyed by bot username**. When a
seated `engine`-type bot's turn starts, the engine resolves its registry
row's `username`, looks the move function up here, runs it post-commit,
and self-applies the returned move, so a bot game needs no external
service. Several bots that share behaviour point their usernames at the
same function and differ by their per-row `botConfig`; distinct behaviour
is a distinct entry. A seated engine bot whose username is absent here
(or an `external` bot with no `webhook_url`) is rejected at seating. The
returned move is validated against `schemas.action` and an illegal one is
rejected exactly like a human's, so a buggy brain fails that seat's turn
(the deadline backstops it) rather than corrupting the game.

##### botSeatable

```ts
botSeatable: boolean | ((args) => boolean);
```

Defined in: [server/packages/rules/src/contract.ts:387](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L387)

Decide whether a bot's declared capabilities (`botConfig`) support a
game with `gameConfig`. The engine gates seating on this before
committing; the Dart `GameRules` twin filters the bot pickers locally.
Return `true` to allow.

##### playerLimits

```ts
playerLimits:
  | PlayerLimits
  | ((args) => PlayerLimits);
```

Defined in: [server/packages/rules/src/contract.ts:367](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L367)

Declare how many seats a game with this config may have. The engine
derives the bounds here and validates the caller's chosen `minPlayers`/
`maxPlayers` against them, so a client can narrow the range for one lobby
(a 2-6 game opened as 3-6) but can never widen it past what these rules can
actually play. Omitting them on a create means exactly these bounds.

This is the authority for a number the rules alone know: `initialState`
receives `playerCount` seats and every hook indexes seats by it, so a game
whose state is a fixed-arity shape MUST bound it here rather than trust the
caller. The Dart `GameModule.playersForConfig` is the twin, used to render
the create dialog; a disagreement is refused rather than coerced.

##### ratingPool

```ts
ratingPool: string | ((args) => string | null) | null;
```

Defined in: [server/packages/rules/src/contract.ts:381](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L381)

Decide whether, and in which pool, a game with these settings is
rated. Return the pool name (e.g. `'rapid'`) or `null` for unrated. The
engine computes `canBeRated = pool != null && !guest` and validates the
client's concrete `rated` assertion against it (rejecting a mismatch).
The Dart `GameRules` keeps a twin of this so the create dialog can gate
the Rated/Casual toggle and send the same value.

##### schemas

```ts
schemas: GameSchemas<TState, TObservation, TAction, TConfig>;
```

Defined in: [server/packages/rules/src/contract.ts:328](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L328)

The payload contracts for this version.

##### timingOptions

```ts
timingOptions:
  | readonly TimingOption[]
  | ((args) => readonly TimingOption[]);
```

Defined in: [server/packages/rules/src/contract.ts:373](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L373)

Declare every timing band this config accepts. The engine validates a
create against these versioned rules after parsing config; the Flutter
creation spec may mirror the same ranges for immediate UI feedback, but it
is never authoritative. Return at least one option.

#### Methods

##### applyAction()

```ts
applyAction(args): Envelope<TState>;
```

Defined in: [server/packages/rules/src/contract.ts:339](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L339)

Apply a player's move. The engine has already confirmed it is this
seat's turn at the expected version, so do not re-check turn order. Only
validate move legality and throw [IllegalMoveError](#illegalmoveerror) if it fails;
the engine renders it as the caller's error. Any other throw is a game
bug and surfaces as a server error.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | [`ApplyActionArgs`](#applyactionargs)\<`TState`, `TAction`, `TConfig`\> |

###### Returns

[`Envelope`](#envelope)\<`TState`\>

##### applyLifecycle()

```ts
applyLifecycle(args): Envelope<TState>;
```

Defined in: [server/packages/rules/src/contract.ts:346](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L346)

Resolve a lifecycle action (`forfeit`/`timeout`) into an envelope.
Lifecycle actions operate on the game from outside its rules. They may
be player-triggered (a resign) or engine-triggered (timeout, purge);
either way the consequence is the game's to decide. Unlike `applyAction`
it cannot be "illegal"; it always resolves.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | [`ApplyLifecycleArgs`](#applylifecycleargs)\<`TState`, `TConfig`\> |

###### Returns

[`Envelope`](#envelope)\<`TState`\>

##### computeObservation()

```ts
computeObservation(args): ObservationSlice<TObservation>;
```

Defined in: [server/packages/rules/src/contract.ts:354](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L354)

Project the state into one seat's view, including what that seat may
see of the transition that produced it (`args.cause`), so the client can
animate. Perfect-info games can use the `passthroughObservation` helper
(which ignores the cause). Within a continued collection, a still-required
seat can answer against an older version only if its projected data
and pending seats are unchanged (the same-view rule).

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | [`ComputeObservationArgs`](#computeobservationargs)\<`TState`, `TAction`, `TConfig`\> |

###### Returns

[`ObservationSlice`](#observationslice)\<`TObservation`\>

##### contentForCreate()?

```ts
contentForCreate?(args): readonly ContentForCreateResult[];
```

Defined in: [server/packages/rules/src/contract.ts:392](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L392)

Optional commercial content selected by this version's validated config.
The engine resolves ownership; this hook never sees accounts, purchases,
provider state, or storage.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | [`ContentForCreateArgs`](#contentforcreateargs)\<`TConfig`\> |

###### Returns

readonly [`ContentForCreateResult`](#contentforcreateresult)[]

##### initialState()

```ts
initialState(args): Envelope<TState>;
```

Defined in: [server/packages/rules/src/contract.ts:332](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L332)

Starting envelope. Draw any setup randomness (deck shuffle, first
player…) from `args.rng`.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | [`InitialStateArgs`](#initialstateargs)\<`TConfig`\> |

###### Returns

[`Envelope`](#envelope)\<`TState`\>

***

### GameSchemas

Defined in: [server/packages/rules/src/contract.ts:303](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L303)

The declarative payload contracts for one `schemaVersion`: the Standard
Schemas the engine uses to parse (and validate) every game payload crossing
the JSON boundary. Keep them transform-free: what parses is what persists,
and the engine re-validates hook-returned state against `state`. Schemas
must validate **synchronously** (every mainstream library does unless you
opt into async refinements); the engine rejects an async schema as a game
bug.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tstate-4"></a> `TState` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tobservation-2"></a> `TObservation` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-taction-3"></a> `TAction` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig-7"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### action

```ts
action: GamePayloadSchema<TAction>;
```

Defined in: [server/packages/rules/src/contract.ts:309](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L309)

A player move's `data`, as submitted by clients and bots.

##### config

```ts
config: GamePayloadSchema<TConfig>;
```

Defined in: [server/packages/rules/src/contract.ts:311](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L311)

The per-instance creation config stored on the game.

##### observation

```ts
observation: GamePayloadSchema<TObservation>;
```

Defined in: [server/packages/rules/src/contract.ts:307](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L307)

One participant's projected view, as returned by `computeObservation`.

##### state

```ts
state: GamePayloadSchema<TState>;
```

Defined in: [server/packages/rules/src/contract.ts:305](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L305)

The pure game payload stored per transition.

***

### InitialStateArgs

Defined in: [server/packages/rules/src/contract.ts:131](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L131)

#### Extends

- `HookContext`\<`TConfig`\>

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tconfig-8"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:128](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L128)

###### Inherited from

`HookContext.config`

##### playerCount

```ts
playerCount: number;
```

Defined in: [server/packages/rules/src/contract.ts:134](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L134)

##### rng

```ts
rng: Rng;
```

Defined in: [server/packages/rules/src/contract.ts:133](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L133)

Deterministic RNG for this transition. See [Rng](#rng-4).

***

### JsonObject

Defined in: [server/packages/rules/src/json.ts:23](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/json.ts#L23)

A JSON object: the shape of `state`, `config`, `data`, and observation
slices, and the constraint every game payload type must satisfy. An
`interface` for the same lazy-resolution reason as `JsonArray`.
Declare *game payload* types as `type` aliases (e.g. via your schema
library's inference), not `interface`s, since a payload `interface` lacks the
implicit index signature this constraint relies on.

#### Indexable

```ts
[key: string]: Json | undefined
```

***

### ObservationSlice

Defined in: [server/packages/rules/src/contract.ts:111](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L111)

One participant's view of the state, produced by `computeObservation`.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tobservation-3"></a> `TObservation` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### data

```ts
data: TObservation;
```

Defined in: [server/packages/rules/src/contract.ts:113](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L113)

What this seat is permitted to see.

##### pendingPlayers

```ts
pendingPlayers: number[];
```

Defined in: [server/packages/rules/src/contract.ts:118](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L118)

Required responders as this seat sees them. May be narrowed from the true set for
hidden-info games (e.g. a Nope window, or a simultaneous-commit round
where revealing that the opponent moved would leak information). It must
stay truthful about the seat *itself*, which the engine enforces.

***

### PlayerLimits

Defined in: [server/packages/rules/src/contract.ts:202](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L202)

The rules-authoritative player bounds for one config, returned by
[GameRules.playerLimits](#playerlimits). `maxPlayers` must be at least `minPlayers`;
a fixed-size game returns the same number twice.

#### Properties

##### maxPlayers

```ts
maxPlayers: number;
```

Defined in: [server/packages/rules/src/contract.ts:206](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L206)

Most seats this config can be played with.

##### minPlayers

```ts
minPlayers: number;
```

Defined in: [server/packages/rules/src/contract.ts:204](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L204)

Fewest seats this config can be played with.

***

### PlayerLimitsArgs

Defined in: [server/packages/rules/src/contract.ts:212](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L212)

A create's chosen config, passed to [GameRules.playerLimits](#playerlimits).
`config` is already parsed against the requested version's config schema, so
a config-driven bound (a "4 or 6 players" choice) can read it directly.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tconfig-9"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:213](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L213)

***

### PortableSchemaViolation

Defined in: [server/packages/rules/src/portable-schema.ts:55](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L55)

A profile violation: where it is, and what is wrong.

#### Properties

##### pointer

```ts
pointer: string;
```

Defined in: [server/packages/rules/src/portable-schema.ts:57](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L57)

JSON pointer into the schema document.

##### problem

```ts
problem: string;
```

Defined in: [server/packages/rules/src/portable-schema.ts:59](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L59)

What the profile requires instead.

***

### RatingPoolArgs

Defined in: [server/packages/rules/src/contract.ts:241](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L241)

The chosen game settings, passed to [GameRules.ratingPool](#ratingpool) at
creation so the game can decide its rating pool (or that the game is
unrated). `config` is already parsed against the requested version's config
schema.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tconfig-10"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### access

```ts
access: GameAccess;
```

Defined in: [server/packages/rules/src/contract.ts:242](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L242)

##### budgetSeconds

```ts
budgetSeconds: number | null;
```

Defined in: [server/packages/rules/src/contract.ts:244](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L244)

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:248](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L248)

##### incrementSeconds

```ts
incrementSeconds: number | null;
```

Defined in: [server/packages/rules/src/contract.ts:245](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L245)

##### maxPlayers

```ts
maxPlayers: number;
```

Defined in: [server/packages/rules/src/contract.ts:247](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L247)

##### minPlayers

```ts
minPlayers: number;
```

Defined in: [server/packages/rules/src/contract.ts:246](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L246)

##### turnSeconds

```ts
turnSeconds: number | null;
```

Defined in: [server/packages/rules/src/contract.ts:243](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L243)

***

### Rng

Defined in: [server/packages/rules/src/contract.ts:53](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L53)

Deterministic per-transition random source, derived by the engine from the
game's stored base seed and the state version the envelope commits as. Draw
freely (`next()` → float in `[0, 1)`, stateful within the invocation);
replaying the transition re-derives the identical sequence, so the game
stays a pure function of (base seed, action log), provided the hook draws
in deterministic code order.

#### Methods

##### next()

```ts
next(): number;
```

Defined in: [server/packages/rules/src/contract.ts:54](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L54)

###### Returns

`number`

***

### TimingOptionsArgs

Defined in: [server/packages/rules/src/contract.ts:233](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L233)

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tconfig-11"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Properties

##### config

```ts
config: TConfig;
```

Defined in: [server/packages/rules/src/contract.ts:234](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L234)

## Type Aliases

### ActionKind

```ts
type ActionKind = "game" | "lifecycle";
```

Defined in: [server/packages/rules/src/contract.ts:43](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L43)

Which species a logged action is. Everything that transitions state is an
*action*; the two species differ by contract: a `game` action is
rules-scoped (game-defined payload, validated by `applyAction`, rejectable
as illegal), a `lifecycle` action is engine-scoped (a
[LifecycleAction](#lifecycleaction) payload, resolved unconditionally by
`applyLifecycle`). Stamped on every logged transition, so replay classifies
the log structurally, never by payload shape.

***

### ActionType

```ts
type ActionType = "user" | "bot" | "system";
```

Defined in: [server/packages/rules/src/contract.ts:34](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L34)

Who performed a logged action.

***

### AnyGameRules

```ts
type AnyGameRules = GameRules<any, any, any, any>;
```

Defined in: [server/packages/rules/src/contract.ts:424](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L424)

A [GameRules](#gamerules) unit with its payload types erased: the type of a rules
entry once it is stored in a [GameModule.versions](#versions) registry that holds
*many* games'/versions' rules whose concrete `TState`/`TAction`/`TConfig`
genuinely differ. That container needs "a `GameRules` for *some* payload
types", an existential TypeScript cannot spell; `any` is the one sanctioned
escape for it (`unknown` cannot, since the config/action params are contravariant
input positions). It is **safe** here because the engine re-validates every
payload against that entry's own `schemas` before invoking a hook, so the
static type was only ever an authoring aid, redundant once the unit is
registered. Authors keep full type-checking by writing
`class X implements GameRules<State, Observation, Action, Config>` (or annotating a
literal `: GameRules<…>`); assigning that into a `versions` map just works,
with no `as`-cast, because `any` disables the variance check at this seam.

***

### BotAction

```ts
type BotAction<TAction, TObservation, TConfig> = (args) => TAction | null;
```

Defined in: [server/packages/rules/src/contract.ts:292](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L292)

One engine bot's move function: the value type in
[GameRules.botActions](#botactions). An optional actor may return null to decline
without a transition.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-taction-4"></a> `TAction` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tobservation-4"></a> `TObservation` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig-12"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | [`BotActionArgs`](#botactionargs)\<`TObservation`, `TConfig`\> |

#### Returns

`TAction` \| `null`

***

### Decision

```ts
type Decision = {
  required: number[];
} & (
  | DecisionOptions & {
  continuing?: false;
}
  | {
  continuing: true;
  optional?: number[];
  seconds?: never;
});
```

Defined in: [server/packages/rules/src/contract.ts:85](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L85)

A fresh decision or the remaining obligations of the current one.

#### Type Declaration

##### required

```ts
required: number[];
```

***

### Envelope

```ts
type Envelope<TState> = {
  state: TState;
} & (
  | {
  next: Decision;
  outcome?: never;
}
  | {
  next?: never;
  outcome: OutcomeEntry[];
});
```

Defined in: [server/packages/rules/src/contract.ts:108](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L108)

Each transition either asks for a decision or finishes with one result per seat.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tstate-5"></a> `TState` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

#### Type Declaration

##### state

```ts
state: TState;
```

***

### GameAccess

```ts
type GameAccess = "public" | "private" | "friends";
```

Defined in: [server/packages/rules/src/contract.ts:31](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L31)

Game visibility.

***

### GamePayloadSchema

```ts
type GamePayloadSchema<Payload> = StandardSchemaV1<Payload, Payload> & StandardJSONSchemaV1<Payload, Payload>;
```

Defined in: [server/packages/rules/src/standard-json-schema.ts:8](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/standard-json-schema.ts#L8)

One game payload declaration: runtime validation plus portable schema
emission from the same transform-free object. Input and output deliberately
share one type: what parses is what persists and what Dart generates.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-payload"></a> `Payload` |

***

### GameResult

```ts
type GameResult = "win" | "loss" | "draw" | "eliminated";
```

Defined in: [server/packages/rules/src/contract.ts:28](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L28)

Per-player result of a finished game.

***

### Json

```ts
type Json = string | number | boolean | null | JsonArray | JsonObject;
```

Defined in: [server/packages/rules/src/json.ts:10](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/json.ts#L10)

Any JSON value. `undefined` is allowed inside objects (treated as an
absent key, matching how schema libraries model optional fields); it never
survives serialization.

***

### LifecycleAction

```ts
type LifecycleAction =
  | {
  expired: number[];
  type: "timeout";
}
  | {
  playerIndex: number;
  type: "forfeit" | "autoForfeit";
};
```

Defined in: [server/packages/rules/src/contract.ts:153](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L153)

The engine-constructed payload of a lifecycle action, recorded verbatim in
the action log (with `kind = 'lifecycle'`). Engine-owned and
version-independent: every game gets these transitions for free, without
declaring them in its schemas. `forfeit` carries the forfeiting seat (a
voluntary resign); `autoForfeit` is the engine-driven variant (account
purge). A timeout records the expired banks, all required seats for a
shared deadline, or an empty list when a reaction window closes.

***

### LifecycleType

```ts
type LifecycleType = LifecycleAction["type"];
```

Defined in: [server/packages/rules/src/contract.ts:25](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L25)

The trigger of a lifecycle action, resolved by the game's `applyLifecycle`
hook. `forfeit` is a voluntary resign; `autoForfeit` the engine-driven
variant (account-deletion purge); `timeout` is the clock. The two forfeits
share a shape (both target `data.playerIndex`) and most games resolve them
identically, but the hook receives the real trigger, so a game may choose
different consequences (e.g. a draw rather than a loss when the seat was
purged).

***

### OutcomeEntry

```ts
type OutcomeEntry = {
  placement: number;
  playerIndex: number;
  result: GameResult;
  score?: number | null;
  teamIndex: number;
};
```

Defined in: [server/packages/rules/src/contract.ts:68](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L68)

One participant's result, recorded when the game ends. `placement`
(1 = best, ties share a value) feeds OpenSkill directly; `teamIndex`
groups players rated together (use `playerIndex` for individual games).

A `type` alias, not an `interface`, on purpose: outcomes are JSON payloads
(persisted, compared by fixture runners), and only a type alias gets the
implicit index signature that makes it assignable to `Json`.

#### Properties

##### placement

```ts
placement: number;
```

Defined in: [server/packages/rules/src/contract.ts:71](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L71)

##### playerIndex

```ts
playerIndex: number;
```

Defined in: [server/packages/rules/src/contract.ts:69](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L69)

##### result

```ts
result: GameResult;
```

Defined in: [server/packages/rules/src/contract.ts:70](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L70)

##### score?

```ts
score?: number | null;
```

Defined in: [server/packages/rules/src/contract.ts:74](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L74)

Optional raw game score, for display or score-based variants.

##### teamIndex

```ts
teamIndex: number;
```

Defined in: [server/packages/rules/src/contract.ts:72](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L72)

***

### TimingOption

```ts
type TimingOption =
  | {
  mode: "untimed";
}
  | {
  maxSeconds: number;
  minSeconds: number;
  mode: "perAction";
}
  | {
  maxBudgetSeconds: number;
  maxIncrementSeconds: number;
  minBudgetSeconds: number;
  minIncrementSeconds: number;
  mode: "budget";
};
```

Defined in: [server/packages/rules/src/contract.ts:222](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L222)

One server-authoritative timing band accepted when creating a game.

An array of bands, rather than one optional range per mode, can represent
disjoint choices such as blitz and daily without silently accepting every
value between them. Labels, slider steps, defaults, and presets remain client
presentation concerns.

***

### TransitionCause

```ts
type TransitionCause<TAction> =
  | {
  data: TAction;
  kind: "game";
  playerIndex: number;
}
  | {
  data: LifecycleAction;
  kind: "lifecycle";
}
  | null;
```

Defined in: [server/packages/rules/src/contract.ts:179](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L179)

The action that produced the state being projected: a `game` action
(`applyAction`), a `lifecycle` action (`applyLifecycle`), or `null` for
the initial frame (`initialState`), which no action produced.

This is how a game tells each seat *what happened*, since pure frame diffing
can't recover causality (identical footprints, hidden-info moves, composite
resolutions). Embed whatever animation/narration cues a seat is permitted
to see into that seat's slice `data` (e.g. a `lastMove` field); visibility
stays game-controlled because the embedding happens inside
`computeObservation`. Cues describe a *transition*: a client should render
them as animation only when it has the frame's predecessor, and as static
"last move" info otherwise.

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-taction-5"></a> `TAction` *extends* [`JsonObject`](#jsonobject) | [`JsonObject`](#jsonobject) |

## Functions

### assertPortableSchema()

```ts
function assertPortableSchema(schema, label): void;
```

Defined in: [server/packages/rules/src/portable-schema.ts:175](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L175)

Throw [PortableSchemaError](#portableschemaerror) unless `schema` is inside the profile.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `schema` | `unknown` |
| `label` | `string` |

#### Returns

`void`

***

### collect()

```ts
function collect(required, options?): Decision;
```

Defined in: [server/packages/rules/src/contract.ts:93](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L93)

Each named actor owes a response.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `required` | `number`[] |
| `options?` | [`DecisionOptions`](#decisionoptions) |

#### Returns

[`Decision`](#decision)

***

### continueWith()

```ts
function continueWith(required, optional?): Decision;
```

Defined in: [server/packages/rules/src/contract.ts:103](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L103)

Preserve the clock while narrowing the outstanding and optional sets.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `required` | `number`[] |
| `optional?` | `number`[] |

#### Returns

[`Decision`](#decision)

***

### getBotSeatable()

```ts
function getBotSeatable<C>(rules, args): boolean;
```

Defined in: [server/packages/rules/src/contract.ts:462](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L462)

Read a fixed setting or evaluate [GameRules.botSeatable](#botseatable) for this game.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-c"></a> `C` *extends* [`JsonObject`](#jsonobject) |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `rules` | `Pick`\<[`GameRules`](#gamerules)\<[`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), `C`\>, `"botSeatable"`\> |
| `args` | [`BotSeatableArgs`](#botseatableargs)\<`C`\> |

#### Returns

`boolean`

***

### getPlayerLimits()

```ts
function getPlayerLimits<C>(rules, args): PlayerLimits;
```

Defined in: [server/packages/rules/src/contract.ts:447](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L447)

Read a fixed setting or evaluate [GameRules.playerLimits](#playerlimits) for this game.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-c-1"></a> `C` *extends* [`JsonObject`](#jsonobject) |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `rules` | `Pick`\<[`GameRules`](#gamerules)\<[`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), `C`\>, `"playerLimits"`\> |
| `args` | [`PlayerLimitsArgs`](#playerlimitsargs)\<`C`\> |

#### Returns

[`PlayerLimits`](#playerlimits-1)

***

### getRatingPool()

```ts
function getRatingPool<C>(rules, args): string | null;
```

Defined in: [server/packages/rules/src/contract.ts:457](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L457)

Read a fixed setting or evaluate [GameRules.ratingPool](#ratingpool) for this game.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-c-2"></a> `C` *extends* [`JsonObject`](#jsonobject) |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `rules` | `Pick`\<[`GameRules`](#gamerules)\<[`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), `C`\>, `"ratingPool"`\> |
| `args` | [`RatingPoolArgs`](#ratingpoolargs)\<`C`\> |

#### Returns

`string` \| `null`

***

### getTimingOptions()

```ts
function getTimingOptions<C>(rules, args): readonly TimingOption[];
```

Defined in: [server/packages/rules/src/contract.ts:452](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L452)

Read a fixed setting or evaluate [GameRules.timingOptions](#timingoptions) for this game.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-c-3"></a> `C` *extends* [`JsonObject`](#jsonobject) |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `rules` | `Pick`\<[`GameRules`](#gamerules)\<[`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), [`JsonObject`](#jsonobject), `C`\>, `"timingOptions"`\> |
| `args` | [`TimingOptionsArgs`](#timingoptionsargs)\<`C`\> |

#### Returns

readonly [`TimingOption`](#timingoption)[]

***

### open()

```ts
function open(optional, options?): Decision;
```

Defined in: [server/packages/rules/src/contract.ts:98](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L98)

A race or interrupt window. No individual owes a response.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `optional` | `number`[] |
| `options?` | `Pick`\<[`DecisionOptions`](#decisionoptions), `"seconds"`\> |

#### Returns

[`Decision`](#decision)

***

### passthroughObservation()

```ts
function passthroughObservation<TState, TAction, TConfig>(args): ObservationSlice<TState>;
```

Defined in: [server/packages/rules/src/helpers.ts:24](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/helpers.ts#L24)

Default `computeObservation` for perfect-information games: every seat sees
the full state and the true pending set. Ignores `args.cause`, since a
perfect-info client can usually infer the transition from consecutive
frames; embed explicit cues in the slice instead when it can't. Note that
under the same-view rule a passthrough game is automatically strict about
simultaneous submissions: any opponent move changes every seat's view.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tstate-6"></a> `TState` *extends* [`JsonObject`](#jsonobject) |
| <a id="type-parameter-taction-6"></a> `TAction` *extends* [`JsonObject`](#jsonobject) |
| <a id="type-parameter-tconfig-13"></a> `TConfig` *extends* [`JsonObject`](#jsonobject) |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | [`ComputeObservationArgs`](#computeobservationargs)\<`TState`, `TAction`, `TConfig`\> |

#### Returns

[`ObservationSlice`](#observationslice)\<`TState`\>

***

### portableSchemaViolations()

```ts
function portableSchemaViolations(schema, pointer?): PortableSchemaViolation[];
```

Defined in: [server/packages/rules/src/portable-schema.ts:87](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L87)

Collect every way `schema` leaves the profile. Empty ⇒ portable.

Reports all violations rather than the first, because a schema written against
the wrong idiom usually breaks in several places at once and fixing them one
build at a time is miserable.

#### Parameters

| Parameter | Type | Default value |
| ------ | ------ | ------ |
| `schema` | `unknown` | `undefined` |
| `pointer?` | `string` | `""` |

#### Returns

[`PortableSchemaViolation`](#portableschemaviolation)[]

***

### turn()

```ts
function turn(seat, options?): Decision;
```

Defined in: [server/packages/rules/src/contract.ts:88](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/contract.ts#L88)

One actor owes a move.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `seat` | `number` |
| `options?` | [`DecisionOptions`](#decisionoptions) |

#### Returns

[`Decision`](#decision)
