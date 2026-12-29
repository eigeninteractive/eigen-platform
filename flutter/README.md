<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://eigeninteractive.com/brand/eigen-lockup-dark-360.png">
  <img src="https://eigeninteractive.com/brand/eigen-lockup-360.png" alt="EigenInteractive" width="270">
</picture>

# EigenInteractive Flutter

The Flutter half of [EigenInteractive](https://eigeninteractive.com): a
server-authoritative engine for turn-based multiplayer games.

`eigen_client` is the pure Dart protocol, domain, clock, and live-session
runtime. `eigen_flutter` adds provider-neutral Flutter integration and reusable
presentation without owning a root app. The complete first-party product lives
in `eigen_shell`, and Firebase is an optional sibling adapter in
`eigen_firebase`. A game supplies a small `GameModule` containing its
client-side rules and presentation.

## Start a game

The recommended flow creates the Cloudflare Worker and Flutter app together:

```bash
pnpm create eigen-game my-game
# or
npm create eigen-game@latest my-game
```

The scaffold installs published npm/pub.dev dependencies; it does not clone the
engine repositories. For an existing app or separate Worker/app repositories,
follow the [manual setup guide](https://eigeninteractive.com/docs/getting-started/manual-setup).

## Add to an app

```yaml
dependencies:
  eigen_flutter: ^0.9.0
  eigen_shell: ^0.1.0 # omit when embedding beneath your own app root
  eigen_firebase: ^0.2.0 # only when the app chooses Firebase
  firebase_core: ^4.15.0
```

Import the framework through its public barrel:

```dart
import 'package:eigen_flutter/eigen_flutter.dart';
import 'package:eigen_firebase/eigen_firebase.dart';
import 'package:eigen_shell/eigen_shell.dart';
```

Do not depend on `eigen_api` directly or deep-import `core/`, `features/`, or
`shared/`. The barrel is the supported game-facing API.

On Android, the Firebase adapter's local-notification dependency requires
compile SDK 37 or newer and core-library desugaring in the application module. `create-eigen-game`
configures it automatically. For a hand-created app, add this to
`android/app/build.gradle.kts`:

```kotlin
android.compileSdk = maxOf(flutter.compileSdkVersion, 37)
android.compileOptions {
    isCoreLibraryDesugaringEnabled = true
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

Boot the app with your module, branding, Worker origin, and generated Firebase
configuration. The standard app targets Android and web, so the public Web
Push key is required deployment configuration; it belongs to the same Firebase
project used for authentication:

```dart
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const firebaseVapidKey = String.fromEnvironment('FIREBASE_VAPID_KEY');
const appHost = String.fromEnvironment('APP_HOST');

Future<void> main() => runEigenShell(
  module: const MyGameModule(),
  config: AppConfig(
    branding: const Branding(appName: 'My Game', seedColor: Colors.indigo),
    engine: EngineConfig(
      apiBaseUrl: apiBaseUrl,
      appHost: appHost.isEmpty ? null : appHost,
    ),
  ),
  initializeAdapter: () => initializeEigenFirebase(
    firebaseOptions: DefaultFirebaseOptions.currentPlatform,
    firebase: FirebaseAdapterConfig(
      googleWebClientId: googleWebClientId,
      vapidKey: firebaseVapidKey,
    ),
    onBackgroundMessage: onBackgroundMessage,
    telemetry: FirebaseTelemetryPolicy.releaseOnly(),
  ),
);
```

Without Firebase, omit `eigen_firebase` and call `runEigenShell` without an
initializer. To embed Eigen into an existing application, omit `eigen_shell`
too and install `EigenFlutterScope` beneath your own `MaterialApp` or
`WidgetsApp`. Auth, notification, and analytics ports default to
unavailable/no-op implementations; another adapter can override them through
`package:eigen_flutter/adapters.dart`.

These are public build-time values. Scaffolded apps keep them in
`app-config.json` and use the same command option for Android and web:

```bash
flutter run --dart-define-from-file=app-config.json
```

Missing or malformed required values are reported together before their
services start. Keep actual secrets on the Worker. Telemetry collection is off
unless the app passes an explicit policy such as `releaseOnly()`.

Connect a game app to Firebase with the package executable:

```bash
dart run eigen_firebase:configure_firebase
```

It runs FlutterFire for Android and web, then derives
`web/firebase-config.js` for the messaging service worker from the Web app
FlutterFire selected. The public VAPID key remains in `app-config.json` because
it is not part of Firebase's app SDK configuration.

## The game boundary

The authoritative TypeScript module declares `state`, `observation`, `action`,
and `config` once. It emits `game-contract.json`; the development-only
`eigen_codegen` package turns that artifact into immutable Dart payloads, a
typed rules base, and fixture copies:

```bash
flutter pub add --dev eigen_codegen
```

```bash
dart run eigen_codegen:generate_payloads \
  --contract ../server/game-contract.json \
  --output lib/game/generated/payloads.dart \
  --fixtures-output test/fixtures
```

Your handwritten Dart code then:

- extends the generated `V<N>RulesBase`;
- implements client-side legality and optional optimistic preview;
- renders the game from `GameContentContext`;
- registers one rules unit per server `schemaVersion`;
- declares the version-independent creation and rules UI.

The server remains authoritative. Shared fixtures run against both languages so
payload and behavior drift fails in tests.

## Example

[`example/`](example/) is a complete Rock–Paper–Scissors client. It deliberately
uses simultaneous hidden commitments to demonstrate per-seat observations and
the valid “do not predict this move” path:

```bash
cd example
flutter pub get
flutter test
flutter build web --release
npx workbox-cli generateSW workbox-config.cjs
```

The package treats Android and web as supported targets, and ships drift's web
runtime as web-only package assets, so an app copies none of it. The generated
scaffold includes the browser Firebase Messaging service worker, Firebase Auth's
web popup flow, cross-origin Worker setup, a Workbox service worker that makes
the web app open offline, and a release web build in CI. See
[Deploy the web app](https://eigeninteractive.com/docs/ship-it/deploy-the-web-app).

## Documentation

- [Quickstart](https://eigeninteractive.com/docs/getting-started/quickstart)
- [The TypeScript + Dart game contract](https://eigeninteractive.com/docs/build-a-game/the-contract)
- [Payload generation](https://eigeninteractive.com/docs/build-a-game/schemas)
- [Rendering a game](https://eigeninteractive.com/docs/build-a-game/rendering)
- [Testing both halves](https://eigeninteractive.com/docs/build-a-game/testing)
- [Deploy the web app](https://eigeninteractive.com/docs/ship-it/deploy-the-web-app)
- [Dart API reference](https://pub.dev/documentation/eigen_flutter/latest/)
- [Versions and compatibility](https://eigeninteractive.com/docs/reference/compatibility)

## Working on the framework

- [CONTRIBUTING.md](CONTRIBUTING.md): local setup, generation, validation,
  changelog entries, and pull requests.
- [MAINTAINERS.md](MAINTAINERS.md): pub.dev setup, releases, version tags, and
  failure recovery.
