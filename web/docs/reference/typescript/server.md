# @eigeninteractive/server

Game Worker configuration, provider contracts and runtime entry points.
The storage layout, projection writers and object RPC are internal.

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

### AvatarsConfig

Defined in: [server/packages/server/src/engine.ts:73](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L73)

Opt-in avatar uploads. Absent → the upload/serve routes are not
mounted and no R2 binding is needed. Built and tested entirely under local
R2 simulation; a real bucket (and thus a card) enters only at deploy.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv"></a> `TEnv` |

#### Properties

##### maxBytes?

```ts
maxBytes?: number;
```

Defined in: [server/packages/server/src/engine.ts:77](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L77)

Max upload size in bytes; defaults to 2 MiB.

#### Methods

##### bucket()

```ts
bucket(env): R2Bucket;
```

Defined in: [server/packages/server/src/engine.ts:75](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L75)

The R2 bucket for avatar objects (key = uid).

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

`R2Bucket`

##### publicBaseUrl()?

```ts
publicBaseUrl?(env): string | undefined;
```

Defined in: [server/packages/server/src/engine.ts:84](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L84)

Public base URL for direct-from-bucket reads: a bucket custom domain
(`https://avatars.game.com`) or an r2.dev URL. Absent/empty → the worker
serves avatars at `/avatars/{uid}` (the zoneless default). Set it and
stored `avatarUrl`s point straight at the bucket, so reads never invoke
the worker. An `env` accessor so dev (unset) and prod (a var) differ with
no code change, the "the flip stays a config change" seam.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

`string` \| `undefined`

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

### ContentDefinition

Defined in: [server/packages/server/src/commerce/types.ts:15](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L15)

#### Properties

##### classification

```ts
classification: ContentClassification;
```

Defined in: [server/packages/server/src/commerce/types.ts:16](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L16)

***

### DeepLinkConfig

Defined in: [server/packages/server/src/engine.ts:53](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L53)

Native deep linking. The Worker generates the two `.well-known` files and
store links from this configuration. Browser `/join` and `/game` routes also
work without it when Flutter is bound as `ASSETS`. Each platform block is
independent: supply only Android, only Apple, or both.

#### Properties

##### android?

```ts
android?: {
  packageName: string;
  sha256CertFingerprints: string[];
  storeUrl?: string;
};
```

Defined in: [server/packages/server/src/engine.ts:54](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L54)

###### packageName

```ts
packageName: string;
```

e.g. `com.eigen.rps`.

###### sha256CertFingerprints

```ts
sha256CertFingerprints: string[];
```

The signing certs' SHA-256 fingerprints (colon-hex), for App Links.

###### storeUrl?

```ts
storeUrl?: string;
```

Play Store URL for the "not installed" fallback.

##### apple?

```ts
apple?: {
  appId: string;
  storeUrl?: string;
};
```

Defined in: [server/packages/server/src/engine.ts:62](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L62)

###### appId

```ts
appId: string;
```

`TEAMID.BUNDLEID`, the Universal Links `appID`.

###### storeUrl?

```ts
storeUrl?: string;
```

App Store URL for the "not installed" fallback.

***

### Engine

Defined in: [server/packages/server/src/worker.ts:5](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/worker.ts#L5)

Export the handler as default and subclass GameDO under the configured binding name.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv-2"></a> `TEnv` |

#### Properties

##### GameDO

```ts
GameDO: new (ctx, env) => BaseGameDO<TEnv>;
```

Defined in: [server/packages/server/src/worker.ts:7](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/worker.ts#L7)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `ctx` | `DurableObjectState` |
| `env` | `TEnv` |

###### Returns

`BaseGameDO`\<`TEnv`\>

##### worker

```ts
worker: ExportedHandler<TEnv>;
```

Defined in: [server/packages/server/src/worker.ts:6](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/worker.ts#L6)

***

### EngineConfig

Defined in: [server/packages/server/src/engine.ts:88](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L88)

Game and bindings shared by the Worker and its Durable Objects.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv-3"></a> `TEnv` |

#### Properties

##### appName

```ts
appName: string;
```

Defined in: [server/packages/server/src/engine.ts:95](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L95)

The whitelabel app's display name, the single source of truth for the
engine's own identity (share metadata and public-page titles today;
FCM titles and share copy later). Deliberately top-level, not nested under
`deepLink`, so there is one place to set it regardless of which optional
feature blocks are enabled.

##### avatars?

```ts
avatars?: AvatarsConfig<TEnv>;
```

Defined in: [server/packages/server/src/engine.ts:114](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L114)

Opt-in avatar uploads. Omit → not mounted.

##### clientOrigins?

```ts
clientOrigins?: readonly string[] | ((env) => readonly string[]);
```

Defined in: [server/packages/server/src/engine.ts:110](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L110)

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

Defined in: [server/packages/server/src/engine.ts:117](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L117)

Opt-in commerce, entitlements, fixed capabilities, and commercial limits.
Omit to mount no commerce routes and enforce no commercial policy.

##### deepLink?

```ts
deepLink?: DeepLinkConfig;
```

Defined in: [server/packages/server/src/engine.ts:112](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L112)

Native deep-link verification and store links. Omit for web-only.

##### gameModule

```ts
gameModule: GameModule;
```

Defined in: [server/packages/server/src/engine.ts:89](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L89)

##### lifecycle?

```ts
lifecycle?: LifecycleOptions;
```

Defined in: [server/packages/server/src/engine.ts:124](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L124)

Cron-backstop tuning: guest-purge/reap windows and batch caps.
Omit for the defaults (`LIFECYCLE_DEFAULTS`); set any subset to
override just those.

##### site?

```ts
site?: SiteConfig;
```

Defined in: [server/packages/server/src/engine.ts:120](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L120)

The public web surface: download page, legal documents, crawler files.
Omit → not mounted (the worker is API-only).

#### Methods

##### d1()

```ts
d1(env): D1Database;
```

Defined in: [server/packages/server/src/engine.ts:97](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L97)

The engine's D1 database (engine-private).

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

`D1Database`

##### gameDO()

```ts
gameDO(env): DurableObjectNamespace<BaseGameDO<TEnv>>;
```

Defined in: [server/packages/server/src/engine.ts:99](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/engine.ts#L99)

The GameDO namespace binding.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `TEnv` |

###### Returns

`DurableObjectNamespace`\<`BaseGameDO`\<`TEnv`\>\>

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

### LegalConfig

Defined in: [server/packages/server/src/site/config.ts:23](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L23)

Optional trusted HTML body fragments for the site's default pages.
The Worker supplies the page layout, styles and footer.

#### Properties

##### dataPractices?

```ts
dataPractices?: readonly string[];
```

Defined in: [server/packages/server/src/site/config.ts:27](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L27)

Plain-text disclosures added to the default privacy policy. Ignored when privacy is replaced.

##### deleteAccount?

```ts
deleteAccount?: string;
```

Defined in: [server/packages/server/src/site/config.ts:28](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L28)

##### privacy?

```ts
privacy?: string;
```

Defined in: [server/packages/server/src/site/config.ts:25](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L25)

##### terms?

```ts
terms?: string;
```

Defined in: [server/packages/server/src/site/config.ts:24](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L24)

***

### LifecycleOptions

Defined in: [server/packages/server/src/lifecycle/cron.ts:32](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L32)

The knobs on the cron backstop, every one optional, so an implementor
overrides only what they mean to and inherits `LIFECYCLE_DEFAULTS` for
the rest. Surfaced as `lifecycle` on `createEngine`. Times are milliseconds.

#### Properties

##### deadlineGraceMs?

```ts
deadlineGraceMs?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:54](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L54)

How far past its committed turn deadline an active game may sit before D1's
copy is treated as diverged. A timed game's alarm fires within its deadline
plus the engine's grace, and that fire writes to D1, so silence well past it
means either the alarm or the mirror write was lost. Generous enough that a
slow platform retry is never mistaken for divergence.

##### guestBatch?

```ts
guestBatch?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:46](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L46)

Max guests purged per run. A daily sweep, so a bounded batch drains a
backlog over a few days rather than doing unbounded work in one run.

##### guestInactivityMs?

```ts
guestInactivityMs?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:37](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L37)

…AND it has had no game activity within this window. Short enough that a
purge is never a painful surprise.

##### guestMaxAgeMs?

```ts
guestMaxAgeMs?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:34](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L34)

A guest is a purge candidate once its account is at least this old…

##### lobbyTtlMs?

```ts
lobbyTtlMs?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:39](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L39)

A lobby nobody started within this window is abandoned and reaped.

##### mirrorStaleMs?

```ts
mirrorStaleMs?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:60](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L60)

How long a non-terminal game may go without any D1 update before it is
reconciled. This is the only signal that finds a *finish* whose D1 apply
failed on an untimed game, which has no deadline to be late for — its row
simply stops changing. Must stay below `untimedActiveTtlMs`, or the reap
aborts such a game before this ever gets to repair it.

##### reapBatch?

```ts
reapBatch?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:48](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L48)

Max games reaped per run (same bounded-batch reasoning).

##### reconcileBatch?

```ts
reconcileBatch?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:64](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L64)

Max games reconciled per run. Each one wakes a Durable Object, so this is
the tightest batch: a backlog is drained over several days rather than
turning a daily sweep into a fan-out.

##### untimedActiveTtlMs?

```ts
untimedActiveTtlMs?: number;
```

Defined in: [server/packages/server/src/lifecycle/cron.ts:43](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/lifecycle/cron.ts#L43)

An untimed active game idle for this long is abandoned. Long, because
untimed games are legitimately slow (correspondence-style) and have no
deadline alarm to lean on, so this is the only backstop that ever ends one.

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

### SiteConfig

Defined in: [server/packages/server/src/site/config.ts:49](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L49)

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

Defined in: [server/packages/server/src/site/config.ts:55](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L55)

Longer download-page prose. Defaults to `tagline`.

##### legal?

```ts
legal?: LegalConfig;
```

Defined in: [server/packages/server/src/site/config.ts:71](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L71)

##### madeByCredit?

```ts
madeByCredit?: string | null;
```

Defined in: [server/packages/server/src/site/config.ts:67](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L67)

Footer credit line. Defaults to “Built with EigenInteractive”. Use `null` to remove it.

##### name?

```ts
name?: string;
```

Defined in: [server/packages/server/src/site/config.ts:51](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L51)

Public game name in titles and OG tags. Defaults to `appName`.

##### ogImage?

```ts
ogImage?: string;
```

Defined in: [server/packages/server/src/site/config.ts:65](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L65)

Path under `public/` to the 1200x630 OG image. Defaults to
`/og-image.png`, the name the
[branding guide](https://eigeninteractive.com/docs/ship-it/branding)
prescribes for the Flutter app's own share card: one image, both
surfaces. The engine never generates images.

##### operator

```ts
operator: OperatorConfig;
```

Defined in: [server/packages/server/src/site/config.ts:68](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L68)

##### primaryColor

```ts
primaryColor: string;
```

Defined in: [server/packages/server/src/site/config.ts:57](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L57)

Hex accent colour, e.g. `#1a237e`. Also the `theme-color`.

##### screenshots?

```ts
screenshots?: string[];
```

Defined in: [server/packages/server/src/site/config.ts:59](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L59)

Filenames under `public/screenshots/`, shown as a scrolling strip.

##### supportHtml?

```ts
supportHtml?: string;
```

Defined in: [server/packages/server/src/site/config.ts:70](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L70)

Optional trusted HTML fragment replacing the default support content.

##### tagline

```ts
tagline: string;
```

Defined in: [server/packages/server/src/site/config.ts:53](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/site/config.ts#L53)

One-sentence hook. The meta description and OG description.

## Type Aliases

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

## Functions

### createEngine()

```ts
function createEngine<TEnv>(config): Engine<TEnv>;
```

Defined in: [server/packages/server/src/worker.ts:22](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/worker.ts#L22)

Configure the Worker and its game objects once.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv-4"></a> `TEnv` *extends* `object` |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `config` | [`EngineConfig`](#engineconfig)\<`TEnv`\> |

#### Returns

[`Engine`](#engine)\<`TEnv`\>

#### Example

```ts
const engine: Engine<Env> = createEngine<Env>({
  gameModule, appName: "My Game",
  d1: env => env.GAME_DB,
  gameDO: env => env.GAME_DO,
});
export class GameDO extends engine.GameDO {}
export default engine.worker;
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
