# eigen_codegen

Development-only code generation for EigenInteractive game contracts.

Add `eigen_codegen` as a development dependency. Generate the immutable Dart
payloads and the two version-specific bases. `<Game>V<N>RulesBase` provides
wire codecs and `<Game>V<N>LocalRulesBase` adds the state codec for offline play.

```sh
dart run eigen_codegen:generate_payloads \
  --contract ../server/game-contract.json \
  --output lib/game/generated/payloads.dart \
  --fixtures-output test/fixtures
```

Use the generated `<Game>V<N>Context` alias for your board. It types the
config, observations, transitions and submitted actions for one rules version.
Implement the four creation hooks in TypeScript and Dart.

Use the same command with `--check` in CI to reject generated drift. Runtime
Flutter APIs live in [`eigen_flutter`](https://pub.dev/packages/eigen_flutter).
