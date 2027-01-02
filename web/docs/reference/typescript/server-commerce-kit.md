# @eigeninteractive/server/commerce-kit

`@eigeninteractive/server/commerce-kit`: the small, sharp things every
commerce adapter needs and none of them should reimplement.

Adapters run on Workers, so there is no Node `crypto` and no provider SDK
that assumes one. What they do all need is the same three primitives: an
HMAC, a comparison that does not leak where two secrets diverge, and a JSON
call whose failures say which provider failed without quoting the token that
failed with it.

## Classes

### ProviderRefusal

Defined in: [server/packages/server/src/commerce/provider-kit.ts:87](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L87)

The provider answered, and what it described is something the engine will
never accept -- a Play purchase holding several subscriptions at once, say.

Distinct from a failure because retrying cannot change it. A claim refusing
one answers 409 rather than 502, and a webhook accepts the notification
rather than asking the provider to resend it for days. The message is logged,
so it must not quote a token.

#### Extends

- `Error`

#### Constructors

##### Constructor

```ts
new ProviderRefusal(message): ProviderRefusal;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:88](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L88)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `message` | `string` |

###### Returns

[`ProviderRefusal`](#providerrefusal)

###### Overrides

`Error.constructor`

***

### ProviderRequestError

Defined in: [server/packages/server/src/commerce/provider-kit.ts:67](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L67)

A provider call that failed, named by provider and status, never by token.

#### Extends

- `Error`

#### Constructors

##### Constructor

```ts
new ProviderRequestError(
   provider,
   status,
   detail
): ProviderRequestError;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:68](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L68)

###### Parameters

| Parameter | Type |
| ------ | ------ |
| `provider` | `string` |
| `status` | `number` |
| `detail` | `string` |

###### Returns

[`ProviderRequestError`](#providerrequesterror)

###### Overrides

`Error.constructor`

#### Properties

##### provider

```ts
readonly provider: string;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:69](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L69)

##### status

```ts
readonly status: number;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:70](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L70)

## Interfaces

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
| <a id="type-parameter-tenv"></a> `TEnv` | `unknown` |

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
| `input` | [`CreateCheckoutInput`](#createcheckoutinput) |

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
| `input` | [`VerifyClaimInput`](#verifyclaiminput) |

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

### CreateCheckoutInput

Defined in: [server/packages/server/src/commerce/types.ts:131](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L131)

#### Properties

##### accountId

```ts
accountId: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:132](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L132)

##### expiresAt

```ts
expiresAt: number;
```

Defined in: [server/packages/server/src/commerce/types.ts:139](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L139)

Latest time the storefront may accept payment authorization, in epoch milliseconds.

##### offer

```ts
offer: CommerceOffer;
```

Defined in: [server/packages/server/src/commerce/types.ts:133](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L133)

##### operationId

```ts
operationId: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:137](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L137)

Stable across retries and suitable for the provider's idempotency key.

##### providerAccountId?

```ts
providerAccountId?: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:141](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L141)

Previously bound provider customer, if one exists.

##### providerReference

```ts
providerReference: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:134](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L134)

##### returnUrl

```ts
returnUrl: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:135](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L135)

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

***

### VerifyClaimInput

Defined in: [server/packages/server/src/commerce/types.ts:119](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L119)

#### Properties

##### accountId

```ts
accountId: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:120](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L120)

##### evidence

```ts
evidence: unknown;
```

Defined in: [server/packages/server/src/commerce/types.ts:128](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L128)

##### expectedProviderReference

```ts
expectedProviderReference: string;
```

Defined in: [server/packages/server/src/commerce/types.ts:127](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L127)

The reference of the offer the claim named. It steers verification -- Play
reads a one-time purchase under its product id, and tells a subscription
from its shape -- but the transaction returned says what was actually
bought, and the ledger records that.

## Type Aliases

### CommerceTransactionState

```ts
type CommerceTransactionState = "pending" | "active" | "grace" | "suspended" | "expired" | "revoked";
```

Defined in: [server/packages/server/src/commerce/types.ts:65](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/types.ts#L65)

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

## Variables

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

## Functions

### basicAuth()

```ts
function basicAuth(id, secret): string;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:110](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L110)

Basic authorization header value for a key/secret pair.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `id` | `string` |
| `secret` | `string` |

#### Returns

`string`

***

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
| `granted` | [`EngineAccessCapability`](server.md#engineaccesscapability) |
| `required` | [`EngineAccessCapability`](server.md#engineaccesscapability) |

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
| `capability` | [`EngineAccessCapability`](server.md#engineaccesscapability) |

#### Returns

`string`

***

### hmacSha256Hex()

```ts
function hmacSha256Hex(secret, message): Promise<string>;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:54](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L54)

HMAC-SHA256 of `message` under `secret`, lowercase hex.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `secret` | `string` |
| `message` | `string` |

#### Returns

`Promise`\<`string`\>

***

### providerJson()

```ts
function providerJson<T>(provider, request): Promise<T>;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:100](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L100)

A JSON call to a provider.

The body of a failed response is truncated into the error: providers put the
useful part first, and an untruncated one is how a token ends up in a log.

#### Type Parameters

| Type Parameter |
| ------ |
| <a id="type-parameter-t"></a> `T` |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `provider` | `string` |
| `request` | `Request` |

#### Returns

`Promise`\<`T`\>

***

### requireSecret()

```ts
function requireSecret(value, name): string;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:115](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L115)

Require a configured secret, naming what is missing rather than failing later.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `value` | `string` \| `undefined` |
| `name` | `string` |

#### Returns

`string`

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
| <a id="type-parameter-tenv-1"></a> `TEnv` |

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `config` | [`CommerceConfig`](server.md#commerceconfig)\<`TEnv`\> |

#### Returns

`ResolvedCommerce`

***

### timingSafeEqualHex()

```ts
function timingSafeEqualHex(expected, signature): boolean;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:60](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L60)

Compare a provider signature with the expected lowercase hex digest.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `expected` | `string` |
| `signature` | `string` |

#### Returns

`boolean`

## References

### AccessGrant

Re-exports [AccessGrant](server.md#accessgrant)

***

### CommerceCatalog

Re-exports [CommerceCatalog](server.md#commercecatalog)

***

### CommerceConfig

Re-exports [CommerceConfig](server.md#commerceconfig)

***

### CommerceOffer

Re-exports [CommerceOffer](server.md#commerceoffer)

***

### CommercialLimit

Re-exports [CommercialLimit](server.md#commerciallimit)

***

### ContentDefinition

Re-exports [ContentDefinition](server.md#contentdefinition)

***

### EngineAccessCapability

Re-exports [EngineAccessCapability](server.md#engineaccesscapability)

***

### EntitlementDefinition

Re-exports [EntitlementDefinition](server.md#entitlementdefinition)
