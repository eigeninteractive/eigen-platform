# EigenInteractive platform

[![Main checks and releases](https://github.com/eigeninteractive/eigen-platform/actions/workflows/release.yml/badge.svg)](https://github.com/eigeninteractive/eigen-platform/actions/workflows/release.yml)

EigenInteractive is a platform for building authoritative, turn-based games:
game authors write deterministic TypeScript rules, the server owns sequencing
and persistence, and generated Dart APIs plus the Flutter runtime deliver typed
game sessions to Android and the web.

This is the canonical implementation repository. The packages and documentation
are published, but the platform remains pre-1.0 and has no production game or
backward-compatibility commitment yet.

## Repository layout

| Path                                       | Responsibility                                                                                              |
| ------------------------------------------ | ----------------------------------------------------------------------------------------------------------- |
| [`server/`](server/)                       | Rules SDK, authoritative kernel, Cloudflare Worker server, testkit, scaffolder, and generated Dart HTTP API |
| [`dart/`](dart/)                           | Pure Dart client runtime and development-only contract generator                                            |
| [`flutter/`](flutter/)                     | Embeddable, provider-neutral Flutter integration and example game                                           |
| [`shell/`](shell/)                         | Complete first-party Flutter application shell and product flows                                            |
| [`firebase/`](firebase/)                   | Optional Firebase telemetry, crash reporting, push, and configuration adapter                               |
| [`web/`](web/)                             | Game-implementor documentation, generated API reference, and documentation Worker                           |
| [`docs/architecture/`](docs/architecture/) | Accepted architecture decisions and current status                                                          |
| [`tool/`](tool/)                           | Whole-repository validation tools                                                                           |

The three component histories were imported without squashing. Their original
repositories are archived as readable history; all active work belongs here.
The exact imported commits are recorded in
[0000-monorepo-import](docs/architecture/0000-monorepo-import.md); package
versions live in the pubspecs and `package.json` files that declare them.

## Getting started

**Building a game?** Follow the [quickstart](https://eigeninteractive.com/docs/getting-started/quickstart).
The scaffolder installs the published packages in your own project.

```bash
npm create eigen-game@latest my-game
```

**Working on the platform?** Follow the [contributor setup](CONTRIBUTING.md#setup)
from this repository's root. Run `./tool/check.sh all` to validate the platform
and build a new game for Android and web.

## Architecture and documentation

The accepted design lives in [`docs/architecture/`](docs/architecture/).
A protocol or game-contract change is one platform change: server behavior,
generated Dart types, Flutter runtime behavior, examples, and documentation must
land together and pass the same commit gate.

The current game-implementor documentation is published from this repository at
[eigeninteractive.com](https://eigeninteractive.com). The accepted architecture
records are normative for new platform work. Maintainer-only upstream
constraints are tracked in [`docs/blockers.md`](docs/blockers.md).

## CI and releases

The [platform workflow](.github/workflows/checks.yml) reports a single required
`check` result. The [branch rules](docs/operations/rulesets.md) describe what
runs before merge and on `main`. See the [release guide](docs/operations/releases.md)
for npm and pub.dev publishing, verification and recovery.

## Contributing and license

Read [`CONTRIBUTING.md`](CONTRIBUTING.md) and the nearest `AGENTS.md` before
changing a component. Report vulnerabilities privately as described in
[`SECURITY.md`](SECURITY.md). EigenInteractive platform source is available
under the [MIT License](LICENSE).
