---

sidebar_position: 4
title: Dart API
description: Hosted, versioned API references for the Eigen Dart and Flutter packages.
---

# Dart API

Game modules use one package and one import:

```dart
import 'package:eigen_flutter/eigen_flutter.dart';
```

**[Open the latest `eigen_flutter` API reference on pub.dev →](https://pub.dev/documentation/eigen_flutter/latest/)**

The generated app starts with the shell. The optional services file imports
`eigen_firebase` only after you [enable push](../ship-it/push.md).

```dart
import 'package:eigen_shell/eigen_shell.dart';
```

**[Open the latest `eigen_shell` API reference on pub.dev →](https://pub.dev/documentation/eigen_shell/latest/)**

**[Open the latest `eigen_firebase` API reference on pub.dev →](https://pub.dev/documentation/eigen_firebase/latest/)**

The public package surfaces are:

| Library                                      | Use it for                                                                                                                 |
| -------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| `package:eigen_flutter/eigen_flutter.dart`   | Embeddable scope, configuration, the Dart `GameModule` / `GameRules` contract, domain vocabulary, and game-facing widgets. |
| `package:eigen_flutter/testing.dart`         | Running the shared TypeScript/Dart contract fixtures from `flutter test`.                                                  |
| `package:eigen_flutter/commerce.dart`        | Storefronts, purchases, restoration and entitlement access.                                                                |
| `package:eigen_client/eigen_client.dart`     | Custom Dart clients, repositories and transport configuration.                                                             |
| `package:eigen_flutter/adapters.dart`        | Supported provider ports used by integration packages, not ordinary game code.                                             |
| `package:eigen_shell/eigen_shell.dart`       | The standard application startup, routing, and complete first-party product.                                               |
| `package:eigen_firebase/eigen_firebase.dart` | Firebase initialization, provider overrides, explicit telemetry policy, and background-message types.                      |

Use `previewMatch` from the main Flutter import for screenshots and tutorials.
`lib/src/`, `shell_support.dart` and `runtime.dart` are implementation details
shared by matching Eigen releases.

For a custom Dart client, set the API origin on Dio and pass it to
`EigenClient(http: dio)`. Use `client.games` for commands and live sessions
and `client.commerce` for checkout. The same import provides
`newGameCreationId()` and `newCheckoutOperationId()` for retryable requests.

## Offline play

The Dart local unit surfaces through the same package a game already imports;
there is no new dependency to add.

- **`GameRules.local`**, in `package:eigen_flutter/eigen_flutter.dart`, returns
  a version's optional `LocalGameRules` unit, or `null` for a version that
  ships no on-device bots.
- **`eigen_codegen:generate_payloads`** additionally emits a `<Game>V<N>State`
  payload type and a `<Game>V<N>LocalRulesBase` implementing the seven codecs
  `LocalGameRules` needs, so a game supplies only its four hooks and
  `botActions`.
- **`package:eigen_client`** — the pure-Dart runtime `eigen_flutter` embeds —
  carries the local kernel and engine directly: `LocalGameRules`, `EigenRng`,
  `LocalGameRecord`, `LocalGameStore`, `BotRunner`, and `LocalGameEngine`. Game
  code never imports this package; the Flutter adapter wires it up.

See [Offline play](../build-a-game/offline-play.md) for how to implement one.

## Guide versus API reference

Use this site to complete a task; use pub.dev to look up an exact constructor,
member, or type:

- [The contract](../build-a-game/the-contract.md) explains what you implement
  on both the TypeScript and Dart sides.
- [Rendering](../build-a-game/rendering.md) covers `GameContentContext`,
  actions, optimistic preview, seats, and widget tests.
- [Creation UI](../build-a-game/creation-ui.md) covers `timingOptions`, `defaultConfig` and
  the typed setup form on the latest rules version.
- [Monetization](../build-a-game/monetization.md) covers `CommerceRepository`,
  `PurchaseGateway` and `HostedStorefront`, offers, entitlements, access, and
  commercial limits.
- [Testing](../build-a-game/testing.md) covers the dedicated testing library.

`eigen_api` is the generated transport package used inside `eigen_client`.
Game apps do not depend on or import it directly. For wire-level lookup, use
the [HTTP API reference](./http-api/eigeninteractive-engine-api.info.mdx) or
[`openapi.json`](pathname:///openapi.json).

## Versioned docs

The `latest` link follows the newest stable package. To inspect the API for a
version pinned in an older app, open that release from the
[`eigen_flutter` versions list](https://pub.dev/packages/eigen_flutter/versions);
pub.dev keeps dartdoc for every published version.
