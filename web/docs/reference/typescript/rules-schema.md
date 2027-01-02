# @eigeninteractive/rules/schema

The portable JSON Schema profile (RFC 0006): the subset of draft 2020-12 that
TypeScript and generated Dart validate *identically*.

This exists because a game's schemas are authored in TypeScript and the Dart
side is generated from their emitted JSON Schema. Derivation is only sound if
the emitted document says exactly what the authoring library enforces, and it
does not by default: `z.tuple([Move, Move])` emits `prefixItems` with no
length bound, which accepts a three-element array that Zod itself rejects. A
validator generated from that document is *weaker than the server*, which is
the one failure mode a contract exists to prevent. So the profile is enforced
at emission and a violation is a build error naming a JSON pointer.

The rule for admitting a keyword: it must constrain the same values in both
languages, and a generator must be able to enforce it. Everything else is
rejected even when a particular generator happens to ignore it harmlessly.

## Classes

### PortableSchemaError

Defined in: [server/packages/rules/src/portable-schema.ts:65](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L65)

Thrown by [assertPortableSchema](#assertportableschema); carries every violation found.

#### Extends

- `Error`

#### Constructors

##### Constructor

```ts
new PortableSchemaError(label, violations): PortableSchemaError;
```

Defined in: [server/packages/rules/src/portable-schema.ts:66](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L66)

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

Defined in: [server/packages/rules/src/portable-schema.ts:67](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L67)

##### violations

```ts
readonly violations: readonly PortableSchemaViolation[];
```

Defined in: [server/packages/rules/src/portable-schema.ts:68](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L68)

## Interfaces

### PortableSchemaViolation

Defined in: [server/packages/rules/src/portable-schema.ts:57](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L57)

A profile violation: where it is, and what is wrong.

#### Properties

##### pointer

```ts
pointer: string;
```

Defined in: [server/packages/rules/src/portable-schema.ts:59](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L59)

JSON pointer into the schema document.

##### problem

```ts
problem: string;
```

Defined in: [server/packages/rules/src/portable-schema.ts:61](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L61)

What the profile requires instead.

## Functions

### assertPortableSchema()

```ts
function assertPortableSchema(schema, label): void;
```

Defined in: [server/packages/rules/src/portable-schema.ts:186](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L186)

Throw [PortableSchemaError](#portableschemaerror) unless `schema` is inside the profile.

#### Parameters

| Parameter | Type |
| ------ | ------ |
| `schema` | `unknown` |
| `label` | `string` |

#### Returns

`void`

***

### portableSchemaViolations()

```ts
function portableSchemaViolations(schema, pointer?): PortableSchemaViolation[];
```

Defined in: [server/packages/rules/src/portable-schema.ts:89](https://github.com/eigeninteractive/eigen-platform/blob/main/server/packages/rules/src/portable-schema.ts#L89)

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
