# Contributing to the Flutter integration

Follow the [platform setup](../CONTRIBUTING.md#setup). The integration and
example share the root pub workspace. From the repository root, run
`./tool/check.sh flutter` to regenerate the framework and example, run tests,
build the web app with its service worker and check the package for publication.
The app shell and Firebase adapter have their own checks in `./tool/check.sh shell`.

Tests and example builds work without a Firebase project. For interactive play,
see the [example guide](example/README.md#running-it).

> [!WARNING]
> Never commit a real game's `.env`, Firebase client files, keystores, or `.p8`
> keys to this engine repository. Firebase client identifiers are public, but
> they belong in the consuming game repository.

## The example

`example/` is Rock–Paper–Scissors: a complete game and the package's
consumer-style integration test. Keep it using the public barrel and a
hand-built `GameContentContext`; do not give it privileged access to internal
libraries.

Its payload types and fixture copies are generated from the server example's
deterministic `game-contract.json`:

```bash
cd flutter/example
dart run eigen_codegen:generate_payloads \
  --contract ../../server/examples/rps/game-contract.json \
  --output lib/src/v1/payloads.dart \
  --fixtures-output test/fixtures
```

Never hand-edit generated payloads or fixture copies. The example is also
included on pub.dev, so treat its code as executable API documentation.

## Working with `eigen_api`

The generated REST client comes from [server/clients/dart](../server/clients/dart)
and is published as `eigen_api`. Update the declared constraint when the
engine moves to a new release line.

Generated response enums include `unknownDefaultOpenApi`. Exhaustive switches
must handle it, normally by presenting an update-required state. It is a
read-side sentinel and must never be serialized back to the server.

## Game contracts and twin fixtures

A game's Worker emits schemas and validated fixtures into one deterministic
`game-contract.json`. The Flutter generator emits payload classes, typed rules
bases, and fixture copies from that artifact.

In separate repositories, pin the contract artifact by checksum and run the
generator in `--check` mode in CI. A fixture or payload change must land with
the matching TypeScript rules change.

## Describing your change

Follow the [platform release notes guide](../CONTRIBUTING.md#release-notes)
and use `cider` for user-visible changes.

## Generated code

`*.g.dart` and `*.freezed.dart` are committed. Consumers do not run
`build_runner` on dependencies, and the committed output lets code generation
plus a clean-diff check detect drift.

Keep `.pubignore` aligned with `.gitignore` so local files, overrides and
credentials stay out of published packages.

## Documentation changes

Document public behavior in [the game guides](../web/docs/) and API details
in `///` comments. See [MAINTAINERS.md](MAINTAINERS.md) for releases.
