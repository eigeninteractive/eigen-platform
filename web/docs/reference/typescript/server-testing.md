# @eigeninteractive/server/testing

`@eigeninteractive/server/testing`: the test-auth recipe, for the engine's own
suite and for implementor test workers alike:

```ts
const engine = createTestEngine(engineConfig);
export class GameDO extends engine.GameDO {}
export default engine.worker;
// a spec:
import { exports } from "cloudflare:workers";
await exports.default.fetch(url, { headers: await testBearer({ uid: "alice" }) });
```

(`exports.default` is the loopback binding to the test worker's default
export, the supported replacement for the deprecated `SELF` fetcher. It
needs `Cloudflare.GlobalProps` to declare `mainModule`; see the engine's
own `test/env.d.ts` for the hand-rolled version, or use `wrangler types`.)

These tokens are exclusively for test workers. The RS256 keypair below is a public fixture (checked in,
shipped in the package); it protects nothing and must never reach a
production config: use `createTestEngine` only in test workers.

## Interfaces

### FakeCommerceEvidence

Defined in: [server/packages/server/src/testing.ts:142](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L142)

#### Properties

##### accountId

```ts
accountId: string;
```

Defined in: [server/packages/server/src/testing.ts:145](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L145)

##### kind?

```ts
kind?: "oneTime" | "subscription";
```

Defined in: [server/packages/server/src/testing.ts:150](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L150)

##### providerReference

```ts
providerReference: string;
```

Defined in: [server/packages/server/src/testing.ts:144](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L144)

##### purchasedAt?

```ts
purchasedAt?: number;
```

Defined in: [server/packages/server/src/testing.ts:147](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L147)

##### refusal?

```ts
refusal?: string;
```

Defined in: [server/packages/server/src/testing.ts:156](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L156)

Answer as a provider that read the purchase and will never accept it.

##### replaces?

```ts
replaces?: string;
```

Defined in: [server/packages/server/src/testing.ts:154](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L154)

The transaction this one replaced, as Play's `linkedPurchaseToken`.

##### requiresAcknowledgement?

```ts
requiresAcknowledgement?: boolean;
```

Defined in: [server/packages/server/src/testing.ts:151](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L151)

##### sealedProviderState?

```ts
sealedProviderState?: string;
```

Defined in: [server/packages/server/src/testing.ts:152](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L152)

##### state?

```ts
state?: CommerceTransactionState;
```

Defined in: [server/packages/server/src/testing.ts:146](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L146)

##### transactionId

```ts
transactionId: string;
```

Defined in: [server/packages/server/src/testing.ts:143](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L143)

##### validFrom?

```ts
validFrom?: number;
```

Defined in: [server/packages/server/src/testing.ts:148](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L148)

##### validUntil?

```ts
validUntil?: number;
```

Defined in: [server/packages/server/src/testing.ts:149](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L149)

***

### FakeCommerceProvider

Defined in: [server/packages/server/src/testing.ts:166](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L166)

A fake provider with the controls a lifecycle test needs.

Reconciliation and acknowledgement are the two places where the engine
depends on a provider doing something later, so a fake that cannot fail,
stall, or refuse to answer cannot prove either of them works.

#### Extends

- [`CommerceProvider`](server-commerce-kit.md#commerceprovider)\<`unknown`\>

#### Properties

##### acknowledged

```ts
readonly acknowledged: string[];
```

Defined in: [server/packages/server/src/testing.ts:171](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L171)

Every transaction this provider was asked to acknowledge, in order.

##### checkouts

```ts
readonly checkouts: {
  accountId: string;
  operationId: string;
  providerReference: string;
  url: string;
}[];
```

Defined in: [server/packages/server/src/testing.ts:181](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L181)

One entry per checkout session the provider actually opened. A replayed
operation identity must not add one.

###### accountId

```ts
accountId: string;
```

###### operationId

```ts
operationId: string;
```

###### providerReference

```ts
providerReference: string;
```

###### url

```ts
url: string;
```

##### key

```ts
readonly key: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:188](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L188)

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`key`](server-commerce-kit.md#key)

##### recovery?

```ts
recovery?: Readonly<Record<string, (env, window) => Promise<CommerceRecoveryPage>>>;
```

Defined in: [server/packages/server/src/commerce/types.ts:203](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L203)

One page per feed. The engine checkpoints it with its notifications.

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`recovery`](server-commerce-kit.md#recovery-1)

##### refreshes

```ts
readonly refreshes: string[];
```

Defined in: [server/packages/server/src/testing.ts:173](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L173)

Requested transaction identities in order.

##### retryCheckout?

```ts
retryCheckout?: boolean;
```

Defined in: [server/packages/server/src/commerce/types.ts:211](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L211)

True only when the provider can safely replay an ambiguous creation with the same input.

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`retryCheckout`](server-commerce-kit.md#retrycheckout)

##### transactions

```ts
readonly transactions: Map<string, Partial<VerifiedCommerceTransaction>>;
```

Defined in: [server/packages/server/src/testing.ts:169](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L169)

Current provider truth per transaction, returned by the next refresh.
A transaction absent from here is one the provider will not answer for.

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
| `env` | `unknown` |
| `transaction` | [`CommerceTransactionReference`](server-commerce-kit.md#commercetransactionreference) |

###### Returns

`Promise`\<`void`\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`acknowledge`](server-commerce-kit.md#acknowledge)

##### clearFailures()

```ts
clearFailures(): void;
```

Defined in: [server/packages/server/src/testing.ts:178](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L178)

###### Returns

`void`

##### createCheckout()?

```ts
createCheckout?(env, input): Promise<CommerceCheckout>;
```

Defined in: [server/packages/server/src/commerce/types.ts:209](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L209)

Open a session whose authorization deadline is at or before input.expiresAt.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `unknown` |
| `input` | [`CreateCheckoutInput`](server-commerce-kit.md#createcheckoutinput) |

###### Returns

`Promise`\<[`CommerceCheckout`](server-commerce-kit.md#commercecheckout)\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`createCheckout`](server-commerce-kit.md#createcheckout)

##### failAcknowledgement()

```ts
failAcknowledgement(message?): void;
```

Defined in: [server/packages/server/src/testing.ts:177](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L177)

Make every `acknowledge` throw until cleared.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `message?` | `string` |

###### Returns

`void`

##### failNextRefresh()

```ts
failNextRefresh(message?): void;
```

Defined in: [server/packages/server/src/testing.ts:175](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L175)

Make the next `refresh` call throw, as a provider outage does.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `message?` | `string` |

###### Returns

`void`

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
| `env` | `unknown` |
| `accountId` | `string` |
| `providerAccountId` | `string` |
| `returnUrl` | `string` |

###### Returns

`Promise`\<[`CommerceManagement`](server-commerce-kit.md#commercemanagement)\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`management`](server-commerce-kit.md#management)

##### products()?

```ts
products?(env, providerReferences): Promise<readonly CommerceProduct[]>;
```

Defined in: [server/packages/server/src/commerce/types.ts:195](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L195)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `unknown` |
| `providerReferences` | readonly `string`[] |

###### Returns

`Promise`\<readonly [`CommerceProduct`](server-commerce-kit.md#commerceproduct)[]\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`products`](server-commerce-kit.md#products)

##### refresh()?

```ts
refresh?(env, transaction): Promise<VerifiedCommerceTransaction>;
```

Defined in: [server/packages/server/src/commerce/types.ts:205](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L205)

Re-read one due purchase. Failures are isolated per purchase.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `unknown` |
| `transaction` | [`CommerceTransactionReference`](server-commerce-kit.md#commercetransactionreference) |

###### Returns

`Promise`\<[`VerifiedCommerceTransaction`](server-commerce-kit.md#verifiedcommercetransaction)\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`refresh`](server-commerce-kit.md#refresh)

##### reportProviderAccount()

```ts
reportProviderAccount(providerAccountId): void;
```

Defined in: [server/packages/server/src/testing.ts:184](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L184)

Report this provider customer on the next checkout instead of the
account's usual one, as a provider confusing two customers would.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `providerAccountId` | `string` |

###### Returns

`void`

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
| `env` | `unknown` |
| `notification` | [`CommerceNotification`](server-commerce-kit.md#commercenotification) |

###### Returns

`Promise`\<
  \| `"pending"`
  \| [`VerifiedCommerceEvent`](server-commerce-kit.md#verifiedcommerceevent)
  \| \{
  `reversal`: `string`;
\}
  \| `null`\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`resolveNotification`](server-commerce-kit.md#resolvenotification)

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

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`validateReference`](server-commerce-kit.md#validatereference)

##### verifyClaim()

```ts
verifyClaim(env, input): Promise<VerifiedCommerceTransaction>;
```

Defined in: [server/packages/server/src/commerce/types.ts:196](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L196)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `unknown` |
| `input` | [`VerifyClaimInput`](server-commerce-kit.md#verifyclaiminput) |

###### Returns

`Promise`\<[`VerifiedCommerceTransaction`](server-commerce-kit.md#verifiedcommercetransaction)\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`verifyClaim`](server-commerce-kit.md#verifyclaim)

##### verifyWebhook()?

```ts
verifyWebhook?(env, request): Promise<
  | CommerceNotification
| null>;
```

Defined in: [server/packages/server/src/commerce/types.ts:198](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L198)

Authenticate before accepting a minimal notification for durable delivery.

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `env` | `unknown` |
| `request` | `Request` |

###### Returns

`Promise`\<
  \| [`CommerceNotification`](server-commerce-kit.md#commercenotification)
  \| `null`\>

###### Inherited from

[`CommerceProvider`](server-commerce-kit.md#commerceprovider).[`verifyWebhook`](server-commerce-kit.md#verifywebhook)

***

### TestTokenOptions

Defined in: [server/packages/server/src/testing.ts:99](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L99)

#### Properties

##### anonymous?

```ts
anonymous?: boolean;
```

Defined in: [server/packages/server/src/testing.ts:101](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L101)

##### claims?

```ts
claims?: Record<string, unknown>;
```

Defined in: [server/packages/server/src/testing.ts:106](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L106)

Override any registered claim (e.g. an expired `exp`, a wrong `aud`).

##### email?

```ts
email?: string;
```

Defined in: [server/packages/server/src/testing.ts:102](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L102)

##### name?

```ts
name?: string;
```

Defined in: [server/packages/server/src/testing.ts:103](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L103)

##### picture?

```ts
picture?: string;
```

Defined in: [server/packages/server/src/testing.ts:104](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L104)

##### uid

```ts
uid: string;
```

Defined in: [server/packages/server/src/testing.ts:100](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L100)

## Variables

### TEST\_PROJECT\_ID

```ts
const TEST_PROJECT_ID: "eigen-test" = "eigen-test";
```

Defined in: [server/packages/server/src/testing.ts:36](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L36)

***

### testFirebaseAdmin

```ts
const testFirebaseAdmin: FirebaseAdminEffects;
```

Defined in: [server/packages/server/src/testing.ts:60](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L60)

No-op Firebase Admin effects for test workers and test Durable Objects.

## Functions

### createTestEngine()

```ts
function createTestEngine<TEnv>(config): Engine<TEnv>;
```

Defined in: [server/packages/server/src/testing.ts:65](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L65)

Build a local test Worker and game objects with test tokens and no push delivery.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-tenv"></a> `TEnv` *extends* `object` |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `config` | [`EngineConfig`](server.md#engineconfig)\<`TEnv`\> |

#### Returns

[`Engine`](server.md#engine)\<`TEnv`\>

***

### fakeCommerceProvider()

```ts
function fakeCommerceProvider(
   products,
   now?,
   key?
): FakeCommerceProvider;
```

Defined in: [server/packages/server/src/testing.ts:188](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L188)

Deterministic provider for commerce lifecycle and implementor conformance tests.

#### Parameters

| Parameter | Type | Default value | Description |
| ------ | ------ | ------ | ------ |
| `products` | readonly ([`CommerceProduct`](server-commerce-kit.md#commerceproduct) & \{ `kind?`: `"oneTime"` \| `"subscription"`; \})[] | `undefined` | - |
| `now?` | () => `number` | `Date.now` | - |
| `key?` | `string` | `"fake"` | The provider key. Give a sweep test its own, so the reconciliation queue it reasons about holds only the rows that test seeded. |

#### Returns

[`FakeCommerceProvider`](#fakecommerceprovider)

***

### mintTestToken()

```ts
function mintTestToken(opts): Promise<string>;
```

Defined in: [server/packages/server/src/testing.ts:109](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L109)

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `opts` | [`TestTokenOptions`](#testtokenoptions) |

#### Returns

`Promise`\<`string`\>

***

### testAccount()

```ts
function testAccount(
   d1,
   userId,
   now?
): Promise<string>;
```

Defined in: [server/packages/server/src/testing.ts:328](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L328)

Provision the account a commerce test is about.

The ledger refuses to write for an account that does not exist, because a
provider notification names an account from its own metadata and that
metadata outlives an erasure. Anything reaching the ledger through the API
has already been provisioned by the auth middleware; a test calling the
ledger directly has to say so itself.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `d1` | `D1Database` |
| `userId` | `string` |
| `now?` | `number` |

#### Returns

`Promise`\<`string`\>

***

### testBearer()

```ts
function testBearer(opts): Promise<Record<string, string>>;
```

Defined in: [server/packages/server/src/testing.ts:128](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L128)

Authorization header for a minted token.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `opts` | [`TestTokenOptions`](#testtokenoptions) |

#### Returns

`Promise`\<`Record`\<`string`, `string`\>\>

***

### testMutationHeaders()

```ts
function testMutationHeaders(opts): Promise<Record<string, string>>;
```

Defined in: [server/packages/server/src/testing.ts:135](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L135)

Headers for an authenticated JSON mutation.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `opts` | [`TestTokenOptions`](#testtokenoptions) |

#### Returns

`Promise`\<`Record`\<`string`, `string`\>\>

***

### testVerifier()

```ts
function testVerifier(): TokenVerifier;
```

Defined in: [server/packages/server/src/testing.ts:70](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L70)

Verify the local test tokens issued by this package.

#### Returns

`TokenVerifier`

***

### withCreationId()

```ts
function withCreationId(
   method,
   path,
   body
): unknown;
```

Defined in: [server/packages/server/src/testing.ts:345](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/testing.ts#L345)

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `method` | `string` |
| `path` | `string` |
| `body` | `unknown` |

#### Returns

`unknown`
