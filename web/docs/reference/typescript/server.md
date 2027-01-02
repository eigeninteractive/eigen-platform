# @eigeninteractive/server

Game Worker configuration, provider contracts and runtime entry points.
The storage layout, projection writers and object RPC are internal.

## Classes

### AuthError

Defined in: [server/packages/server/src/auth/identity.ts:7](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L7)

Authentication failure safe to report to an engine client.

#### Extends

- `Error`

#### Constructors

##### Constructor

```ts
new AuthError(message?): AuthError;
```

Defined in: web/node\_modules/.pnpm/typescript@6.0.3/node\_modules/typescript/lib/lib.es5.d.ts:1080

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `message?` | `string` |

###### Returns

[`AuthError`](#autherror)

###### Inherited from

`Error.constructor`

##### Constructor

```ts
new AuthError(message?, options?): AuthError;
```

Defined in: web/node\_modules/.pnpm/typescript@6.0.3/node\_modules/typescript/lib/lib.es5.d.ts:1080

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `message?` | `string` |
| `options?` | `ErrorOptions` |

###### Returns

[`AuthError`](#autherror)

###### Inherited from

`Error.constructor`

***

### `abstract` BaseGameDO

Defined in: [server/packages/server/src/do/game-do.ts:118](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L118)

Durable Object base class that owns one authoritative game session.

A game Worker subclasses this once to supply its [gameModule](#gamemodule) and D1
binding. Do not override command, socket, alarm, or persistence behavior:
the base class owns the serialized game loop and applies engine migrations
on activation.

#### Example

```ts
export class GameDO extends BaseGameDO<Env> {
  protected readonly gameModule = gameModule;
  protected d1(env: Env) {
    return env.GAME_DB;
  }
}
```

#### Extends

- `DurableObject`\<`TEnv`\>

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv"></a> `TEnv` |

#### Implements

- `GameStub`

#### Constructors

##### Constructor

```ts
new BaseGameDO<TEnv>(ctx, env): BaseGameDO<TEnv>;
```

Defined in: [server/packages/server/src/do/game-do.ts:132](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L132)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `ctx` | `DurableObjectState` |
| `env` | `TEnv` |

###### Returns

[`BaseGameDO`](#abstract-basegamedo)\<`TEnv`\>

###### Overrides

`DurableObject<TEnv>.constructor`

#### Properties

##### gameModule

```ts
abstract protected readonly gameModule: GameModule;
```

Defined in: [server/packages/server/src/do/game-do.ts:120](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L120)

The implementor's game: the `versions` map the engine dispatches on.

#### Methods

##### abort()

```ts
abort(
   gameId,
   expectedSeq,
   idleBefore
): Promise<void>;
```

Defined in: [server/packages/server/src/do/game-do.ts:390](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L390)

Only reap the revision selected by cron. A command may have finished
the game or refreshed its activity since D1 was read.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `gameId` | `string` |
| `expectedSeq` | `number` |
| `idleBefore` | `number` |

###### Returns

`Promise`\<`void`\>

###### Implementation of

`GameStub.abort`

##### alarm()

```ts
alarm(): Promise<void>;
```

Defined in: [server/packages/server/src/do/game-do.ts:960](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L960)

A timeout is derived from committed state, not submitted, so it carries no
caller identity. It is idempotent because the kernel abstains once the state it was derived from
has moved on, so a double fire, a retry after an alarm handler throws, and a
race with a latent on-time action all resolve the same way. `handle()`
re-arms the alarm for the next turn on its way out.

###### Returns

`Promise`\<`void`\>

###### Overrides

`DurableObject.alarm`

##### d1()

```ts
abstract protected d1(env): D1Database;
```

Defined in: [server/packages/server/src/do/game-do.ts:123](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L123)

The EngineConfig seam: the engine never assumes binding names, so the
subclass picks the D1 database off its own Env.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

`D1Database`

##### fetch()

```ts
fetch(request): Promise<Response>;
```

Defined in: [server/packages/server/src/do/game-do.ts:979](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L979)

The worker routes the upgrade here after authenticating; the principal
header is worker-set (never client-supplied; the worker strips inbound
headers when forwarding). One socket serves the game's whole lifetime and
carries one message kind, the per-seat `SessionSnapshot`. A
not-yet-seated user's socket receives the envelope with no frame until the
roster contains them, which is how it learns the game started at all.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `request` | `Request` |

###### Returns

`Promise`\<`Response`\>

###### Implementation of

`GameStub.fetch`

###### Overrides

`DurableObject.fetch`

##### firebaseAdmin()

```ts
protected firebaseAdmin(env): FirebaseAdminEffects;
```

Defined in: [server/packages/server/src/do/game-do.ts:126](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L126)

Optional Firebase push delivery. Tests override this with the explicit
fake exported by `@eigeninteractive/server/testing`.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

[`FirebaseAdminEffects`](#firebaseadmineffects)

##### frames()

```ts
frames(args): Promise<{
  finalized: boolean;
  frames: FrameMessage[];
  latestVersion: number | null;
}>;
```

Defined in: [server/packages/server/src/do/game-do.ts:1168](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L1168)

Project a version range for one seat (null = public viewer, replay
only). Live rows serve the stored frame; compacted/ratings rows
re-project. Raw state never leaves the DO.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `args` | \{ `from`: `number`; `isReplay?`: `boolean`; `seat`: `number` \| `null`; `to`: `number`; \} |
| `args.from` | `number` |
| `args.isReplay?` | `boolean` |
| `args.seat` | `number` \| `null` |
| `args.to` | `number` |

###### Returns

`Promise`\<\{
  `finalized`: `boolean`;
  `frames`: `FrameMessage`[];
  `latestVersion`: `number` \| `null`;
\}\>

###### Implementation of

`GameStub.frames`

##### handle()

```ts
handle(cmd): Promise<CommandResult>;
```

Defined in: [server/packages/server/src/do/game-do.ts:145](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L145)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `cmd` | `SingleCommand` |

###### Returns

`Promise`\<`CommandResult`\>

###### Implementation of

`GameStub.handle`

##### localRecord()

```ts
localRecord(
   gameId,
   from,
   to
): Promise<LocalRecord | null>;
```

Defined in: [server/packages/server/src/do/game-do.ts:267](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L267)

A local game's stored log: raw state and the action that produced it, plus
the seed they were all derived from.

This is the one place raw state leaves the object, and it is safe for the
same reason it is useful: a local game has exactly one human, the caller,
who played every one of these transitions on their own device and still
holds them there. There is no other participant for the disclosure to be
against. The origin gate is restated here rather than trusted from the
route, because "raw state never leaves the DO" is worth guarding at the
object that owns it.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `gameId` | `string` |
| `from` | `number` |
| `to` | `number` |

###### Returns

`Promise`\<`LocalRecord` \| `null`\>

###### Implementation of

`GameStub.localRecord`

##### localTransitions()

```ts
localTransitions(cmd): Promise<LocalBatchResult>;
```

Defined in: [server/packages/server/src/do/game-do.ts:191](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L191)

Import a run of a local game's transitions, in order, under one gate entry.

The device already played these against the Dart twin of these rules; this
replays them through the authoritative ones, so the server's copy is
produced by the TypeScript rules and a disagreement surfaces as a rejection
rather than being taken on trust. Each transition commits through exactly
the live `action`/`forfeit` path — same guards, same frames, same log — so
an imported game is indistinguishable from a played one afterwards.

Three things differ, and only three: the whole run is one request, the
per-commit D1 summary mirror is collapsed into one write at the end (a
hundred-move game would otherwise cost a hundred round trips for a row
nothing reads until it settles), and the first rejection stops the batch
and is REPORTED rather than thrown, because everything before it is
already committed and permanent.

###### Parameters

| Parameter | Type | Description |
| ------ | ------ | ------ |
| `cmd` | \{ `actor`: `Principal`; `fromVersion`: `number`; `gameId`: `string`; `kind`: `"local-transitions"`; `transitions`: `LocalTransition`[]; \} | - |
| `cmd.actor` | `Principal` | The game's creator: the only principal a local game has. |
| `cmd.fromVersion` | `number` | The version the device believes the server is at. The import is append-only, so a mismatch means another device already appended and this batch is refused whole (`stateUpdated`). |
| `cmd.gameId` | `string` | - |
| `cmd.kind` | `"local-transitions"` | Import a run of a local game's transitions into the authoritative object, in order, as one request. A batch rather than one command per transition because a finished local game is a whole transcript: sending it move by move would cost a Worker and a Durable Object request each, and would let a client stop halfway through with the server's copy in a state the device never saw. |
| `cmd.transitions` | `LocalTransition`[] | - |

###### Returns

`Promise`\<`LocalBatchResult`\>

###### Implementation of

`GameStub.localTransitions`

##### reconcile()

```ts
reconcile(gameId): Promise<ReconcileReport>;
```

Defined in: [server/packages/server/src/do/game-do.ts:922](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L922)

Re-derive D1's read model from this object's committed state, and finish any
post-commit work that never landed.

The repair counterpart to the fire-and-forget mirror. `#mirrorD1` writes the
roster/summary rows off the response path and gives up after its retries,
because a commit whose truth is already durable must not fail on a read
model — which leaves D1 stale with nothing to notice. Likewise a finish whose
D1 apply failed keeps its outbox row precisely so this can retry it. Both are
the same defect from D1's side (a game that stopped being updated), and both
are fixed by the same act: write what the DO knows.

Deliberately does NOT lazy-init. Lazy init reads the games row *from D1*, so
an object with no `meta` has nothing more authoritative than the row it would
be repairing — reconciling it would read the stale copy and write it straight
back, reporting success. No meta row means this object never committed
anything, and the answer is honestly "nothing to reconcile".

The writes here are **awaited**, unlike the post-commit mirror: a repair that
failed silently is worse than no repair, because the operator or sweep that
asked for it would believe the divergence was resolved.

Idempotent, so a sweep may call it on a healthy game: the mirror is rewritten
to the same values, `repokeFinish` reports nothing to do, and the alarm
already matches.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `gameId` | `string` |

###### Returns

`Promise`\<`ReconcileReport`\>

###### Implementation of

`GameStub.reconcile`

##### session()

```ts
session(gameId, userId): Promise<SessionSnapshot | null>;
```

Defined in: [server/packages/server/src/do/game-do.ts:1002](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L1002)

The snapshot over RPC, for the HTTP paths that have no socket.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `gameId` | `string` |
| `userId` | `string` \| `null` |

###### Returns

`Promise`\<`SessionSnapshot` \| `null`\>

###### Implementation of

`GameStub.session`

##### webSocketClose()

```ts
webSocketClose(): Promise<void>;
```

Defined in: [server/packages/server/src/do/game-do.ts:1015](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L1015)

###### Returns

`Promise`\<`void`\>

###### Overrides

`DurableObject.webSocketClose`

##### webSocketError()

```ts
webSocketError(_ws, error): Promise<void>;
```

Defined in: [server/packages/server/src/do/game-do.ts:1021](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L1021)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `_ws` | `WebSocket` |
| `error` | `unknown` |

###### Returns

`Promise`\<`void`\>

###### Overrides

`DurableObject.webSocketError`

##### webSocketMessage()

```ts
webSocketMessage(ws): Promise<void>;
```

Defined in: [server/packages/server/src/do/game-do.ts:1007](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/do/game-do.ts#L1007)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `ws` | `WebSocket` |

###### Returns

`Promise`\<`void`\>

###### Overrides

`DurableObject.webSocketMessage`

***

### HttpError

Defined in: [server/packages/server/src/http.ts:56](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/http.ts#L56)

#### Extends

- `Error`

#### Constructors

##### Constructor

```ts
new HttpError(
   status,
   message,
   code?,
   retryAfterSeconds?
): HttpError;
```

Defined in: [server/packages/server/src/http.ts:64](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/http.ts#L64)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `status` | `400` \| `401` \| `403` \| `404` \| `409` \| `413` \| `415` \| `422` \| `429` \| `500` \| `502` |
| `message` | `string` |
| `code?` | `ErrorCode` |
| `retryAfterSeconds?` | `number` |

###### Returns

[`HttpError`](#httperror)

###### Overrides

`Error.constructor`

#### Properties

##### code

```ts
readonly code: ErrorCode | undefined;
```

Defined in: [server/packages/server/src/http.ts:58](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/http.ts#L58)

##### retryAfterSeconds

```ts
readonly retryAfterSeconds: number | undefined;
```

Defined in: [server/packages/server/src/http.ts:62](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/http.ts#L62)

Seconds the caller should wait before retrying, rendered as the
`Retry-After` header. Set only on a 429 (see `ErrorCode.rateLimited`);
`undefined` everywhere else.

##### status

```ts
readonly status: 400 | 401 | 403 | 404 | 409 | 413 | 415 | 422 | 429 | 500 | 502;
```

Defined in: [server/packages/server/src/http.ts:57](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/http.ts#L57)

## Interfaces

### AccessGrant

Defined in: [server/packages/server/src/commerce/types.ts:26](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L26)

Permissions, content ownership, and limits contributed by one source.

#### Extended by

- [`EntitlementDefinition`](#entitlementdefinition)

#### Properties

##### content?

```ts
content?: readonly ContentGrant[];
```

Defined in: [server/packages/server/src/commerce/types.ts:28](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L28)

##### limits?

```ts
limits?: readonly CommercialLimit[];
```

Defined in: [server/packages/server/src/commerce/types.ts:29](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L29)

##### permissions?

```ts
permissions?: readonly EngineAccessCapability[];
```

Defined in: [server/packages/server/src/commerce/types.ts:27](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L27)

***

### AccessSnapshot

Defined in: [server/packages/server/src/commerce/types.ts:249](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L249)

#### Properties

##### content

```ts
content: ContentGrant[];
```

Defined in: [server/packages/server/src/commerce/types.ts:252](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L252)

##### entitlements

```ts
entitlements: ActiveEntitlement[];
```

Defined in: [server/packages/server/src/commerce/types.ts:250](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L250)

##### limits

```ts
limits: LimitAccess[];
```

Defined in: [server/packages/server/src/commerce/types.ts:253](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L253)

##### permissions

```ts
permissions: EngineAccessCapability[];
```

Defined in: [server/packages/server/src/commerce/types.ts:251](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L251)

***

### AuthClaims

Defined in: [server/packages/server/src/auth/identity.ts:8](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L8)

#### Properties

##### email

```ts
email: string | null;
```

Defined in: [server/packages/server/src/auth/identity.ts:11](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L11)

##### isAnonymous

```ts
isAnonymous: boolean;
```

Defined in: [server/packages/server/src/auth/identity.ts:10](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L10)

##### name

```ts
name: string | null;
```

Defined in: [server/packages/server/src/auth/identity.ts:12](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L12)

##### picture

```ts
picture: string | null;
```

Defined in: [server/packages/server/src/auth/identity.ts:13](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L13)

##### uid

```ts
uid: string;
```

Defined in: [server/packages/server/src/auth/identity.ts:9](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L9)

***

### CommerceCatalog

Defined in: [server/packages/server/src/commerce/types.ts:55](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L55)

#### Properties

##### botTiers?

```ts
botTiers?: Readonly<Record<string, string>>;
```

Defined in: [server/packages/server/src/commerce/types.ts:62](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L62)

The bots priced differently from the rest, by registered bot id. Every bot
this does not list is in `standard` (`DEFAULT_BOT_TIER`).

##### content?

```ts
content?: Readonly<Record<string, Readonly<Record<string, ContentDefinition>>>>;
```

Defined in: [server/packages/server/src/commerce/types.ts:59](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L59)

##### entitlements

```ts
entitlements: readonly EntitlementDefinition[];
```

Defined in: [server/packages/server/src/commerce/types.ts:57](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L57)

##### free

```ts
free: AccessGrant;
```

Defined in: [server/packages/server/src/commerce/types.ts:56](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L56)

##### offers

```ts
offers: readonly CommerceOffer[];
```

Defined in: [server/packages/server/src/commerce/types.ts:58](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L58)

***

### CommerceCheckout

Defined in: [server/packages/server/src/commerce/types.ts:105](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L105)

#### Properties

##### expiresAt?

```ts
expiresAt?: number;
```

Defined in: [server/packages/server/src/commerce/types.ts:110](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L110)

Provider session expiry in epoch milliseconds, when known.

##### providerAccountId?

```ts
providerAccountId?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:112](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L112)

Returned when checkout created or resolved a provider customer.

##### recovery?

```ts
recovery?: CommerceNotification;
```

Defined in: [server/packages/server/src/commerce/types.ts:107](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L107)

Private follow-up for a browser that never returns.

##### url

```ts
url: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:108](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L108)

***

### CommerceConfig

Defined in: [server/packages/server/src/commerce/types.ts:215](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L215)

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv-1"></a> `TEnv` |

#### Properties

##### catalog

```ts
catalog: CommerceCatalog;
```

Defined in: [server/packages/server/src/commerce/types.ts:216](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L216)

##### now?

```ts
now?: () => number;
```

Defined in: [server/packages/server/src/commerce/types.ts:219](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L219)

Test seam. Production uses `Date.now`.

###### Returns

`number`

##### providers

```ts
providers: readonly CommerceProvider<TEnv>[];
```

Defined in: [server/packages/server/src/commerce/types.ts:217](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L217)

***

### CommerceManagement

Defined in: [server/packages/server/src/commerce/types.ts:115](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L115)

#### Properties

##### url

```ts
url: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:116](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L116)

***

### CommerceNotification

Defined in: [server/packages/server/src/commerce/types.ts:146](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L146)

Minimal durable work. Use opaque IDs and encrypt any required credential.
Never include the webhook body, personal data or a raw receipt.

#### Properties

##### kind

```ts
kind: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:148](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L148)

##### providerEventId

```ts
providerEventId: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:147](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L147)

##### reference

```ts
reference: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:149](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L149)

##### sealedProviderState?

```ts
sealedProviderState?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:150](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L150)

***

### CommerceOffer

Defined in: [server/packages/server/src/commerce/types.ts:37](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L37)

#### Properties

##### description

```ts
description: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:41](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L41)

##### entitlements

```ts
entitlements: readonly string[];
```

Defined in: [server/packages/server/src/commerce/types.ts:43](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L43)

##### key

```ts
key: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:39](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L39)

Stable logical key used by clients and analytics.

##### kind

```ts
kind: "oneTime" | "subscription";
```

Defined in: [server/packages/server/src/commerce/types.ts:42](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L42)

##### name

```ts
name: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:40](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L40)

##### providerReferences

```ts
providerReferences: Readonly<Record<string, string>>;
```

Defined in: [server/packages/server/src/commerce/types.ts:52](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L52)

Public, provider-owned sellable references. The engine treats each value
as opaque; the matching adapter defines its form -- a Stripe Price, a
Razorpay Plan, a Google Play product id, or a Play subscription's
`{productId}:{basePlanId}`. Secret credentials remain in bindings.

##### repeatable?

```ts
repeatable?: boolean;
```

Defined in: [server/packages/server/src/commerce/types.ts:45](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L45)

Defaults to false. Enable only for intentionally repeatable support/tip offers.

***

### CommerceProduct

Defined in: [server/packages/server/src/commerce/types.ts:99](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L99)

#### Properties

##### currencyCode?

```ts
currencyCode?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:102](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L102)

##### displayPrice

```ts
displayPrice: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:101](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L101)

##### providerReference

```ts
providerReference: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:100](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L100)

***

### CommerceProvider

Defined in: [server/packages/server/src/commerce/types.ts:187](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L187)

A provider boundary. Implementations perform all remote verification.

#### Extended by

- [`FakeCommerceProvider`](server-testing.md#fakecommerceprovider)

#### Type Parameters

| Type Parameter | Default type |
| ------ | ------ |
| <a id="type-parameter-tenv-2"></a> `TEnv` | `unknown` |

#### Properties

##### key

```ts
readonly key: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:188](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L188)

##### recovery?

```ts
recovery?: Readonly<Record<string, (env, window) => Promise<CommerceRecoveryPage>>>;
```

Defined in: [server/packages/server/src/commerce/types.ts:203](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L203)

One page per feed. The engine checkpoints it with its notifications.

##### retryCheckout?

```ts
retryCheckout?: boolean;
```

Defined in: [server/packages/server/src/commerce/types.ts:211](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L211)

True only when the provider can safely replay an ambiguous creation with the same input.

#### Methods

##### acknowledge()?

```ts
acknowledge?(env, transaction): Promise<void>;
```

Defined in: [server/packages/server/src/commerce/types.ts:207](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L207)

Runs only after the normalized transaction and grants commit.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `transaction` | [`CommerceTransactionReference`](#commercetransactionreference) |

###### Returns

`Promise`\<`void`\>

##### createCheckout()?

```ts
createCheckout?(env, input): Promise<CommerceCheckout>;
```

Defined in: [server/packages/server/src/commerce/types.ts:209](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L209)

Open a session whose authorization deadline is at or before input.expiresAt.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `input` | `CreateCheckoutInput` |

###### Returns

`Promise`\<[`CommerceCheckout`](#commercecheckout)\>

##### management()?

```ts
management?(
   env,
   accountId,
   providerAccountId,
   returnUrl
): Promise<CommerceManagement>;
```

Defined in: [server/packages/server/src/commerce/types.ts:212](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L212)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `accountId` | `string` |
| `providerAccountId` | `string` |
| `returnUrl` | `string` |

###### Returns

`Promise`\<[`CommerceManagement`](#commercemanagement)\>

##### products()?

```ts
products?(env, providerReferences): Promise<readonly CommerceProduct[]>;
```

Defined in: [server/packages/server/src/commerce/types.ts:195](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L195)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `providerReferences` | readonly `string`[] |

###### Returns

`Promise`\<readonly [`CommerceProduct`](#commerceproduct)[]\>

##### refresh()?

```ts
refresh?(env, transaction): Promise<VerifiedCommerceTransaction>;
```

Defined in: [server/packages/server/src/commerce/types.ts:205](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L205)

Re-read one due purchase. Failures are isolated per purchase.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `transaction` | [`CommerceTransactionReference`](#commercetransactionreference) |

###### Returns

`Promise`\<[`VerifiedCommerceTransaction`](#verifiedcommercetransaction)\>

##### resolveNotification()?

```ts
resolveNotification?(env, notification): Promise<
  | "pending"
  | VerifiedCommerceEvent
  | {
  reversal: string;
}
| null>;
```

Defined in: [server/packages/server/src/commerce/types.ts:201](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L201)

Read current state. A pending operation needs another check. A reversal
names a transaction whose one-time grant must end, even before a claim.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `notification` | [`CommerceNotification`](#commercenotification) |

###### Returns

`Promise`\<
  \| `"pending"`
  \| [`VerifiedCommerceEvent`](#verifiedcommerceevent)
  \| \{
  `reversal`: `string`;
\}
  \| `null`\>

##### validateReference()?

```ts
validateReference?(providerReference, kind): void;
```

Defined in: [server/packages/server/src/commerce/types.ts:194](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L194)

Throws when a catalog reference cannot name anything this provider sells as
an offer of `kind`. Called for every offer at `createEngine`, so a
misspelt reference is a deploy failure rather than a refused purchase.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `providerReference` | `string` |
| `kind` | `"oneTime"` \| `"subscription"` |

###### Returns

`void`

##### verifyClaim()

```ts
verifyClaim(env, input): Promise<VerifiedCommerceTransaction>;
```

Defined in: [server/packages/server/src/commerce/types.ts:196](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L196)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `input` | `VerifyClaimInput` |

###### Returns

`Promise`\<[`VerifiedCommerceTransaction`](#verifiedcommercetransaction)\>

##### verifyWebhook()?

```ts
verifyWebhook?(env, request): Promise<CommerceNotification | null>;
```

Defined in: [server/packages/server/src/commerce/types.ts:198](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L198)

Authenticate before accepting a minimal notification for durable delivery.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |
| `request` | `Request` |

###### Returns

`Promise`\<[`CommerceNotification`](#commercenotification) \| `null`\>

***

### CommerceRecoveryPage

Defined in: [server/packages/server/src/commerce/types.ts:160](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L160)

#### Properties

##### next?

```ts
next?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:162](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L162)

##### notifications

```ts
notifications: CommerceNotification[];
```

Defined in: [server/packages/server/src/commerce/types.ts:161](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L161)

***

### CommerceRecoveryWindow

Defined in: [server/packages/server/src/commerce/types.ts:154](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L154)

A fixed time window in epoch milliseconds. Continue with the opaque cursor.

#### Properties

##### cursor?

```ts
cursor?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:157](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L157)

##### from

```ts
from: number;
```

Defined in: [server/packages/server/src/commerce/types.ts:155](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L155)

##### until

```ts
until: number;
```

Defined in: [server/packages/server/src/commerce/types.ts:156](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L156)

***

### CommerceTransactionReference

Defined in: [server/packages/server/src/commerce/types.ts:177](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L177)

#### Properties

##### accountId

```ts
accountId: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:179](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L179)

##### acknowledgementPending

```ts
acknowledgementPending: boolean;
```

Defined in: [server/packages/server/src/commerce/types.ts:183](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L183)

##### kind

```ts
kind: "oneTime" | "subscription";
```

Defined in: [server/packages/server/src/commerce/types.ts:181](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L181)

##### providerReference

```ts
providerReference: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:180](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L180)

##### providerTransactionId

```ts
providerTransactionId: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:178](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L178)

##### sealedProviderState?

```ts
sealedProviderState?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:182](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L182)

***

### ContentDefinition

Defined in: [server/packages/server/src/commerce/types.ts:15](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L15)

#### Properties

##### classification

```ts
classification: ContentClassification;
```

Defined in: [server/packages/server/src/commerce/types.ts:16](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L16)

***

### ContentGrant

Defined in: [server/packages/server/src/commerce/types.ts:7](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L7)

A stable, game-owned noun below the engine-owned `content.use` verb.

#### Extended by

- [`SelectedContent`](#selectedcontent)

#### Properties

##### collection

```ts
collection: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:8](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L8)

##### id

```ts
id: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:9](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L9)

***

### EngineConfig

Defined in: [server/packages/server/src/engine.ts:108](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L108)

The EngineConfig seam: the engine never assumes binding names, so the
implementor picks bindings off their own Env. Annotate the accessors' `env`
parameter and both type arguments infer.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv-3"></a> `TEnv` |
| <a id="type-parameter-tdo"></a> `TDO` *extends* [`BaseGameDO`](#abstract-basegamedo)\<`TEnv`\> |

#### Properties

##### appName

```ts
appName: string;
```

Defined in: [server/packages/server/src/engine.ts:115](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L115)

The whitelabel app's display name, the single source of truth for the
engine's own identity (share metadata and public-page titles today;
FCM titles and share copy later). Deliberately top-level, not nested under
`deepLink`, so there is one place to set it regardless of which optional
feature blocks are enabled.

##### avatars?

```ts
avatars?: AvatarsConfig<TEnv>;
```

Defined in: [server/packages/server/src/engine.ts:134](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L134)

Opt-in avatar uploads. Omit → not mounted.

##### clientOrigins?

```ts
clientOrigins?: readonly string[] | ((env) => readonly string[]);
```

Defined in: [server/packages/server/src/engine.ts:130](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L130)

Browser origins allowed to call the engine from a different origin.

Same-origin requests always work. When omitted, the engine trusts the
exact origin from the conventional `WEB_APP_ORIGIN` var when it is set.
Supply this option to replace that default for multiple or otherwise
non-standard browser origins. Paths and wildcards are intentionally
unsupported. The list also protects browser WebSocket upgrades, whose
`Origin` header is not governed by CORS.

Set an empty list to disable the `WEB_APP_ORIGIN` default.

##### commerce?

```ts
commerce?: CommerceConfig<TEnv>;
```

Defined in: [server/packages/server/src/engine.ts:137](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L137)

Opt-in commerce, entitlements, fixed capabilities, and commercial limits.
Omit to mount no commerce routes and enforce no commercial policy.

##### deepLink?

```ts
deepLink?: DeepLinkConfig;
```

Defined in: [server/packages/server/src/engine.ts:132](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L132)

Native deep-link verification and store links. Omit for web-only.

##### gameModule

```ts
gameModule: GameModule;
```

Defined in: [server/packages/server/src/engine.ts:109](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L109)

##### lifecycle?

```ts
lifecycle?: LifecycleOptions;
```

Defined in: [server/packages/server/src/engine.ts:144](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L144)

Cron-backstop tuning: guest-purge/reap windows and batch caps.
Omit for the defaults (`LIFECYCLE_DEFAULTS`); set any subset to
override just those.

##### site?

```ts
site?: SiteConfig;
```

Defined in: [server/packages/server/src/engine.ts:140](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L140)

The public web surface: download page, legal documents, crawler files.
Omit → not mounted (the worker is API-only).

##### testing?

```ts
testing?: {
  auth: TokenVerifier;
  firebaseAdmin(env): FirebaseAdminEffects;
};
```

Defined in: [server/packages/server/src/engine.ts:149](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L149)

Explicit test-only replacements for session verification and Admin
effects. Supplying them together prevents a fake verifier from
accidentally turning missing production credentials into a nullable
runtime path. Leave unset in production.

###### auth

```ts
auth: TokenVerifier;
```

###### firebaseAdmin()

```ts
firebaseAdmin(env): FirebaseAdminEffects;
```

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

[`FirebaseAdminEffects`](#firebaseadmineffects)

#### Methods

##### d1()

```ts
d1(env): D1Database;
```

Defined in: [server/packages/server/src/engine.ts:117](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L117)

The engine's D1 database (engine-private).

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

`D1Database`

##### gameDO()

```ts
gameDO(env): DurableObjectNamespace<TDO>;
```

Defined in: [server/packages/server/src/engine.ts:119](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L119)

The GameDO namespace binding.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

`DurableObjectNamespace`\<`TDO`\>

***

### EntitlementDefinition

Defined in: [server/packages/server/src/commerce/types.ts:32](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L32)

Permissions, content ownership, and limits contributed by one source.

#### Extends

- [`AccessGrant`](#accessgrant)

#### Properties

##### content?

```ts
content?: readonly ContentGrant[];
```

Defined in: [server/packages/server/src/commerce/types.ts:28](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L28)

###### Inherited from

[`AccessGrant`](#accessgrant).[`content`](#content)

##### key

```ts
key: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:34](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L34)

Stable logical key, independent of any storefront product identifier.

##### limits?

```ts
limits?: readonly CommercialLimit[];
```

Defined in: [server/packages/server/src/commerce/types.ts:29](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L29)

###### Inherited from

[`AccessGrant`](#accessgrant).[`limits`](#limits)

##### permissions?

```ts
permissions?: readonly EngineAccessCapability[];
```

Defined in: [server/packages/server/src/commerce/types.ts:27](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L27)

###### Inherited from

[`AccessGrant`](#accessgrant).[`permissions`](#permissions)

***

### FirebaseAdminEffects

Defined in: [server/packages/server/src/firebase/admin-effects.ts:14](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/firebase/admin-effects.ts#L14)

The Firebase Admin effects used by authenticated engine paths.

#### Methods

##### notifyUser()

```ts
notifyUser(
   d1,
   userId,
   message
): Promise<void>;
```

Defined in: [server/packages/server/src/firebase/admin-effects.ts:16](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/firebase/admin-effects.ts#L16)

Send one notification through the engine's registered-device store.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `d1` | `D1Database` |
| `userId` | `string` |
| `message` | `NotificationMessage` |

###### Returns

`Promise`\<`void`\>

***

### LegalConfig

Defined in: [server/packages/server/src/site/config.ts:29](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L29)

Legal document overrides. Each is an HTML **fragment**: body content only,
no document wrapper; the engine supplies the shell, styling and footer.
Omitted documents fall back to the engine's generic templates.

A fragment is inserted as-is, so it is the implementor's own trusted markup
with their own values already written in. There are no placeholders to fill:
the engine's defaults take an [OperatorConfig](#operatorconfig) as typed props, which is
what a template's tokens used to stand in for.

#### Properties

##### dataPractices?

```ts
dataPractices?: readonly string[];
```

Defined in: [server/packages/server/src/site/config.ts:33](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L33)

Plain-text disclosures added to the default privacy policy. Ignored when privacy is replaced.

##### deleteAccount?

```ts
deleteAccount?: string;
```

Defined in: [server/packages/server/src/site/config.ts:34](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L34)

##### privacy?

```ts
privacy?: string;
```

Defined in: [server/packages/server/src/site/config.ts:31](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L31)

##### terms?

```ts
terms?: string;
```

Defined in: [server/packages/server/src/site/config.ts:30](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L30)

***

### OperatorConfig

Defined in: [server/packages/server/src/site/config.ts:9](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L9)

The legal entity publishing the game. Required whenever `site` is present:
the default legal documents take it as a prop and cannot render without it.

#### Properties

##### contactEmail

```ts
contactEmail: string;
```

Defined in: [server/packages/server/src/site/config.ts:15](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L15)

Support and privacy contact address.

##### effectiveDate

```ts
effectiveDate: string;
```

Defined in: [server/packages/server/src/site/config.ts:18](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L18)

Effective date of the legal documents, as displayed. A plain string, not a
Date, since it is prose and its format is the operator's choice.

##### jurisdiction

```ts
jurisdiction: string;
```

Defined in: [server/packages/server/src/site/config.ts:13](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L13)

Governing jurisdiction, e.g. `India`.

##### name

```ts
name: string;
```

Defined in: [server/packages/server/src/site/config.ts:11](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L11)

Legal entity name. Also the page footers' copyright holder.

***

### RatingDelta

Defined in: server/packages/kernel/dist/index.d.ts:144

One rated identity's before → after, exactly the rating_history row minus
store keys. Computed by the D1 applier inside the rating CAS and delivered
on the post-finish ratings transition (the `kind: "ratings"` action).

#### Properties

##### displayAfter

```ts
displayAfter: number;
```

Defined in: server/packages/kernel/dist/index.d.ts:152

##### displayBefore

```ts
displayBefore: number;
```

Defined in: server/packages/kernel/dist/index.d.ts:149

##### displayChange

```ts
displayChange: number;
```

Defined in: server/packages/kernel/dist/index.d.ts:153

##### identity

```ts
identity: RatingIdentity;
```

Defined in: server/packages/kernel/dist/index.d.ts:145

##### muAfter

```ts
muAfter: number;
```

Defined in: server/packages/kernel/dist/index.d.ts:150

##### muBefore

```ts
muBefore: number;
```

Defined in: server/packages/kernel/dist/index.d.ts:147

##### pool

```ts
pool: string;
```

Defined in: server/packages/kernel/dist/index.d.ts:146

##### sigmaAfter

```ts
sigmaAfter: number;
```

Defined in: server/packages/kernel/dist/index.d.ts:151

##### sigmaBefore

```ts
sigmaBefore: number;
```

Defined in: server/packages/kernel/dist/index.d.ts:148

***

### SelectedContent

Defined in: [server/packages/server/src/commerce/types.ts:229](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L229)

One content choice snapshotted onto a game at creation.

#### Extends

- [`ContentGrant`](#contentgrant)

#### Properties

##### classification

```ts
classification: ContentClassification;
```

Defined in: [server/packages/server/src/commerce/types.ts:231](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L231)

##### collection

```ts
collection: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:8](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L8)

###### Inherited from

[`ContentGrant`](#contentgrant).[`collection`](#collection)

##### id

```ts
id: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:9](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L9)

###### Inherited from

[`ContentGrant`](#contentgrant).[`id`](#id)

##### ownership

```ts
ownership: ContentOwnershipScope;
```

Defined in: [server/packages/server/src/commerce/types.ts:230](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L230)

***

### SiteConfig

Defined in: [server/packages/server/src/site/config.ts:55](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L55)

The public web surface a deployed game serves on its own host: download page,
legal documents, and the crawler files. Absent → none of it is mounted and
the worker stays API-only.

The scaffold reserves these paths for the Worker with Static Assets'
`run_worker_first`; customize legal prose through this typed config.

#### Properties

##### description?

```ts
description?: string;
```

Defined in: [server/packages/server/src/site/config.ts:61](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L61)

Longer download-page prose. Defaults to `tagline`.

##### legal?

```ts
legal?: LegalConfig;
```

Defined in: [server/packages/server/src/site/config.ts:77](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L77)

##### madeByCredit?

```ts
madeByCredit?: string | null;
```

Defined in: [server/packages/server/src/site/config.ts:73](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L73)

Footer credit line. Defaults to [DEFAULT\_CREDIT](#default_credit); `null` removes it.

##### name?

```ts
name?: string;
```

Defined in: [server/packages/server/src/site/config.ts:57](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L57)

Public game name in titles and OG tags. Defaults to `appName`.

##### ogImage?

```ts
ogImage?: string;
```

Defined in: [server/packages/server/src/site/config.ts:71](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L71)

Path under `public/` to the 1200x630 OG image. Defaults to
`/og-image.png`, the name the
[branding guide](https://eigeninteractive.com/docs/ship-it/branding)
prescribes for the Flutter app's own share card: one image, both
surfaces. The engine never generates images.

##### operator

```ts
operator: OperatorConfig;
```

Defined in: [server/packages/server/src/site/config.ts:74](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L74)

##### primaryColor

```ts
primaryColor: string;
```

Defined in: [server/packages/server/src/site/config.ts:63](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L63)

Hex accent colour, e.g. `#1a237e`. Also the `theme-color`.

##### screenshots?

```ts
screenshots?: string[];
```

Defined in: [server/packages/server/src/site/config.ts:65](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L65)

Filenames under `public/screenshots/`, shown as a scrolling strip.

##### supportHtml?

```ts
supportHtml?: string;
```

Defined in: [server/packages/server/src/site/config.ts:76](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L76)

Optional trusted HTML fragment replacing the default support content.

##### tagline

```ts
tagline: string;
```

Defined in: [server/packages/server/src/site/config.ts:59](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L59)

One-sentence hook. The meta description and OG description.

***

### TokenVerifier

Defined in: [server/packages/server/src/auth/identity.ts:15](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L15)

#### Methods

##### verify()

```ts
verify(token): Promise<AuthClaims>;
```

Defined in: [server/packages/server/src/auth/identity.ts:16](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/auth/identity.ts#L16)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `token` | `string` |

###### Returns

`Promise`\<[`AuthClaims`](#authclaims)\>

***

### VerifiedCommerceEvent

Defined in: [server/packages/server/src/commerce/types.ts:166](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L166)

A provider-authenticated notification resolved to current provider state.

#### Properties

##### accountId?

```ts
accountId?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:173](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L173)

The Eigen account the provider says the purchase belongs to. Absent when
it names none -- a Play resubscription made from the Play Store carries no
obfuscated account id -- and the ledger then attributes the transaction
through the row it already has, or the one it replaced.

##### transaction

```ts
transaction: VerifiedCommerceTransaction;
```

Defined in: [server/packages/server/src/commerce/types.ts:174](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L174)

***

### VerifiedCommerceTransaction

Defined in: [server/packages/server/src/commerce/types.ts:68](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L68)

Provider output after server-side verification. Never accepted from a client.

#### Properties

##### kind

```ts
kind: "oneTime" | "subscription";
```

Defined in: [server/packages/server/src/commerce/types.ts:74](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L74)

Must match the configured logical offer kind.

##### providerAccountId?

```ts
providerAccountId?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:80](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L80)

Provider customer/account id, when the provider exposes one.

##### providerReference

```ts
providerReference: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:72](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L72)

What this transaction serves now. A subscription's may change over its
life (a plan change), and the ledger moves it to the matching offer.

##### providerTransactionId

```ts
providerTransactionId: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:69](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L69)

##### purchasedAt

```ts
purchasedAt: number;
```

Defined in: [server/packages/server/src/commerce/types.ts:76](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L76)

##### replacesProviderTransactionId?

```ts
replacesProviderTransactionId?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:96](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L96)

The transaction this one replaced at the provider, when it says so: Play
issues a new purchase token for every plan change and for a resubscription
after a lapse, and names the old token as `linkedPurchaseToken`. The ledger
ends the replaced transaction, so the old token's grants do not outlive it,
and attributes this one through it when the provider names no account.

##### requiresAcknowledgement?

```ts
requiresAcknowledgement?: boolean;
```

Defined in: [server/packages/server/src/commerce/types.ts:88](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L88)

True when the provider requires a post-ledger acknowledgement.

##### sealedProviderState?

```ts
sealedProviderState?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:86](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L86)

Adapter-sealed state needed for later verification (for example an
encrypted Play purchase token). It MUST be safe to persist in D1 and MUST
never contain a plaintext receipt, token, or payment credential.

##### state

```ts
state: CommerceTransactionState;
```

Defined in: [server/packages/server/src/commerce/types.ts:75](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L75)

##### validFrom

```ts
validFrom: number;
```

Defined in: [server/packages/server/src/commerce/types.ts:77](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L77)

##### validUntil?

```ts
validUntil?: number;
```

Defined in: [server/packages/server/src/commerce/types.ts:78](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L78)

## Type Aliases

### CommerceTransactionState

```ts
type CommerceTransactionState = "pending" | "active" | "grace" | "suspended" | "expired" | "revoked";
```

Defined in: [server/packages/server/src/commerce/types.ts:65](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L65)

***

### CommercialLimit

```ts
type CommercialLimit =
  | {
  maximum: number;
  metric: CommercialMetric;
  period: CommercialPeriod;
}
  | {
  maximum: "noCommercialLimit";
  metric: CommercialMetric;
};
```

Defined in: [server/packages/server/src/commerce/types.ts:23](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L23)

***

### CommercialMetric

```ts
type CommercialMetric = "game.create.success" | "games.openCreated" | "bot.game.success";
```

Defined in: [server/packages/server/src/commerce/types.ts:19](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L19)

***

### CommercialPeriod

```ts
type CommercialPeriod =
  | {
  kind: "calendarMonth";
  timezone: "UTC";
}
  | {
  kind: "subscriptionPeriod";
}
  | {
  kind: "lifetime";
}
  | {
  kind: "concurrent";
};
```

Defined in: [server/packages/server/src/commerce/types.ts:21](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L21)

***

### ContentClassification

```ts
type ContentClassification = "sharedRuleset" | "cosmetic";
```

Defined in: [server/packages/server/src/commerce/types.ts:12](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L12)

***

### ContentOwnershipScope

```ts
type ContentOwnershipScope = "creator" | "eachParticipant" | "viewer";
```

Defined in: [server/packages/server/src/commerce/types.ts:13](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L13)

***

### EngineAccessCapability

```ts
type EngineAccessCapability =
  | {
  kind: "app.access";
}
  | {
  access: GameAccess;
  kind: "game.create";
}
  | {
  access: GameAccess;
  kind: "game.join";
}
  | {
  kind: "game.create.rated";
}
  | {
  kind: "bot.use";
  tier: string;
}
  | {
  collection: string;
  id: string;
  kind: "content.use";
}
  | {
  kind: "replay.read";
};
```

Defined in: [server/packages/server/src/commerce/types.ts:4](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L4)

The engine-owned commercial authorization vocabulary.

## Variables

### DEADLINE\_GRACE\_MS

```ts
const DEADLINE_GRACE_MS: 750 = 750;
```

Defined in: server/packages/kernel/dist/index.d.ts:392

Grace window (ms) added to every deadline comparison so a player who
submits on time is not rejected because network latency carried the request
past the deadline. Keep it small relative to per-action `turnSeconds`
windows. Clients display the actual deadline.

***

### DEFAULT\_BOT\_TIER

```ts
const DEFAULT_BOT_TIER: "standard" = "standard";
```

Defined in: [server/packages/server/src/commerce/capability.ts:14](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/capability.ts#L14)

The tier of every bot `botTiers` does not list.

Every bot belongs to exactly one tier, so a `bot.use` grant always names one
and covers only that one. There is deliberately no grant meaning "every bot":
it is the grant a free profile reaches for to keep ordinary bots free, and it
would quietly cover the paid tiers too. A deployment that prices no bot grants
`standard`; one that sells a tier grants `standard` free and the paid tier
through an entitlement.

***

### DEFAULT\_CREDIT

```ts
const DEFAULT_CREDIT: "Built with EigenInteractive" = "Built with EigenInteractive";
```

Defined in: [server/packages/server/src/site/config.ts:43](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L43)

The credit line in every page footer. Set `site.madeByCredit` to your own
string, or to `null` to drop it.

The footer links whichever part of the line reads `EigenInteractive`, so a
custom credit that names the engine gets the link too, and one that does not
renders as plain text rather than pointing somewhere it never mentioned.

## Functions

### capabilityAllows()

```ts
function capabilityAllows(granted, required): boolean;
```

Defined in: [server/packages/server/src/commerce/capability.ts:83](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/capability.ts#L83)

Whether a grant covers a requirement. A grant covers exactly the resource it
names and nothing wider: a creation access mode, a bot tier, a content item.
As with `game.create`, there is no unparameterized grant standing for "all of
them", because that is the grant that silently gives away what a deployment
sells.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `granted` | [`EngineAccessCapability`](#engineaccesscapability) |
| `required` | [`EngineAccessCapability`](#engineaccesscapability) |

#### Returns

`boolean`

***

### capabilityKey()

```ts
function capabilityKey(capability): string;
```

Defined in: [server/packages/server/src/commerce/capability.ts:60](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/capability.ts#L60)

Stable structural identity for set membership, logs, and error details.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `capability` | [`EngineAccessCapability`](#engineaccesscapability) |

#### Returns

`string`

***

### createEngine()

```ts
function createEngine<TEnv, TDO>(cfg): ExportedHandler<TEnv>;
```

Defined in: [server/packages/server/src/engine.ts:493](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L493)

Creates the complete Cloudflare Worker for one game deployment.

Call this once from the default export of `src/index.ts`. The returned
handler mounts the authenticated game API, WebSocket upgrades, scheduled
lifecycle work, and any configured public/deep-link routes. Game
implementors provide only [EngineConfig.gameModule](#gamemodule-1) and binding
accessors; routes, persistence, migrations, authentication, and session
dispatch stay engine-owned.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv-4"></a> `TEnv` *extends* `object` |
| <a id="type-parameter-tdo-1"></a> `TDO` *extends* [`BaseGameDO`](#abstract-basegamedo)\<`TEnv`\> |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `cfg` | [`EngineConfig`](#engineconfig)\<`TEnv`, `TDO`\> |

#### Returns

`ExportedHandler`\<`TEnv`\>

#### Example

```ts
export default createEngine({
  gameModule,
  appName: "My Game",
  d1: (env: Env) => env.GAME_DB,
  gameDO: (env: Env) => env.GAME_DO,
});
```

***

### deriveBotKey()

```ts
function deriveBotKey(masterSecret, botId): Promise<string>;
```

Defined in: [server/packages/server/src/bot/bot-auth.ts:60](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/bot/bot-auth.ts#L60)

The per-bot signing key as base64, **the operator utility**. This is the
one value an external bot's owner is given, and the only one they need: it
is what they HMAC their request bodies with. The master
`BOT_SIGNING_SECRET` never leaves the operator, and because every bot's key
is derived from it, registering a bot needs no new secret and no redeploy.

Base64 to match the signature transport encoding. Equivalent to:

```
echo -n "<botId>" | openssl dgst -sha256 -hmac "<BOT_SIGNING_SECRET>" -binary | base64
```

Treat the result as a credential: it authenticates that bot to the engine
for as long as it is registered. Rotating one bot's key means rotating the
master secret, which rotates every bot's key, so issue per-bot keys only to
owners you would re-issue all of them for.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `masterSecret` | `string` |
| `botId` | `string` |

#### Returns

`Promise`\<`string`\>

***

### displayRating()

```ts
function displayRating(mu, sigma): number;
```

Defined in: server/packages/kernel/dist/index.d.ts:157

max(0, round((mu − 3σ) · 40)): the one server-side home of the display
formula (the client mirrors it for optimistic display only).

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `mu` | `number` |
| `sigma` | `number` |

#### Returns

`number`

***

### openApiDocument()

```ts
function openApiDocument(version): OpenAPIObject;
```

Defined in: [server/packages/server/src/engine.ts:574](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L574)

Build the API document from an inert app: route handlers never run, so
the context can refuse everything. `appName` is an unused placeholder here:
with `deepLink: null` the landing route (its only reader) is never mounted.

`version` is an argument rather than a constant in here because it has
exactly one correct value, `@eigeninteractive/server`'s own, and changesets
owns that value. Baked in as a literal it silently disagrees with the package
on the first release: nothing reads it back, and the CI drift check only
compares this file against itself, so the lie survives every check. The Dart
client's pubspec is stamped from the same source for the same reason.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `version` | `string` |

#### Returns

`OpenAPIObject`

***

### resolveCommerce()

```ts
function resolveCommerce<TEnv>(config): ResolvedCommerce;
```

Defined in: [server/packages/server/src/commerce/catalog.ts:77](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/catalog.ts#L77)

Validate a deployment catalog once, before any request can reach it.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv-5"></a> `TEnv` |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `config` | [`CommerceConfig`](#commerceconfig)\<`TEnv`\> |

#### Returns

`ResolvedCommerce`
