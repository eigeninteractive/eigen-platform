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

The [quickstart](https://eigeninteractive.com/docs/getting-started/quickstart)
covers prerequisites and the first match. Run `npm run dev` from the generated project. Better Auth provides guest and email sign-in locally.

## Add to an existing app

For game UI inside your own Flutter app, run:

```bash
flutter pub add eigen_flutter
```

Import `package:eigen_flutter/eigen_flutter.dart` for the game-facing API.
To add the app shell with Better Auth, run the following command.

```bash
flutter pub add eigen_shell
```

Follow the [manual setup guide](https://eigeninteractive.com/docs/getting-started/manual-setup#create-the-flutter-app)
for Android build settings and app startup. The
[example entry point](https://github.com/eigeninteractive/eigen-platform/blob/main/flutter/example/lib/main.dart)
shows how to connect a game module to the shell.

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
- supplies typed creation settings on the latest rules and shared instructions on the module.

The server remains authoritative. Shared fixtures run against both languages so
payload and behavior drift fails in tests.

## Example

[Rock–Paper–Scissors](https://github.com/eigeninteractive/eigen-platform/tree/main/flutter/example)
demonstrates simultaneous moves, hidden commitments and per-seat observations.
Its README covers testing, web builds and interactive play.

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

See the [Flutter contributor guide](https://github.com/eigeninteractive/eigen-platform/blob/main/flutter/CONTRIBUTING.md)
for setup, code generation and validation.
