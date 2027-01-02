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

Defined in: [server/packages/server/src/commerce/provider-kit.ts:54](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L54)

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

Defined in: [server/packages/server/src/commerce/provider-kit.ts:55](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L55)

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

Defined in: [server/packages/server/src/commerce/provider-kit.ts:34](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L34)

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

Defined in: [server/packages/server/src/commerce/provider-kit.ts:35](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L35)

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

Defined in: [server/packages/server/src/commerce/provider-kit.ts:36](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L36)

##### status

```ts
readonly status: number;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:37](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L37)

## Functions

### basicAuth()

```ts
function basicAuth(id, secret): string;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:77](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L77)

Basic authorization header value for a key/secret pair.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `id` | `string` |
| `secret` | `string` |

#### Returns

`string`

***

### hmacSha256Hex()

```ts
function hmacSha256Hex(secret, message): Promise<string>;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:21](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L21)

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

Defined in: [server/packages/server/src/commerce/provider-kit.ts:67](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L67)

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

Defined in: [server/packages/server/src/commerce/provider-kit.ts:82](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L82)

Require a configured secret, naming what is missing rather than failing later.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `value` | `string` \| `undefined` |
| `name` | `string` |

#### Returns

`string`

***

### timingSafeEqualHex()

```ts
function timingSafeEqualHex(expected, signature): boolean;
```

Defined in: [server/packages/server/src/commerce/provider-kit.ts:27](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/server/src/commerce/provider-kit.ts#L27)

Compare a provider signature with the expected lowercase hex digest.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `expected` | `string` |
| `signature` | `string` |

#### Returns

`boolean`
